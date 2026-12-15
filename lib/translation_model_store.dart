import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:mariannmt_wrapper/mariannmt_wrapper.dart';
import 'package:path_provider/path_provider.dart';

class TranslationModelStore {
  TranslationModelStore._();

  static final TranslationModelStore instance = TranslationModelStore._();

  static const _releaseApi =
      'https://api.github.com/repos/danihmorais/ReadCon/releases/latest';
  static const _maxAssetSize = 80 * 1024 * 1024;
  static const _maxModelFileSize = 64 * 1024 * 1024;

  static const _pairs = <String, _TranslationModelPair>{
    'en-pt': _TranslationModelPair(
      id: 'enpt',
      assetName: 'translation-en-pt.zip',
      modelFile: 'model.enpt.intgemm.alphas.bin',
      vocabularyFile: 'vocab.enpt.spm',
    ),
    'pt-en': _TranslationModelPair(
      id: 'pten',
      assetName: 'translation-pt-en.zip',
      modelFile: 'model.pten.intgemm.alphas.bin',
      vocabularyFile: 'vocab.pten.spm',
    ),
  };

  final Set<String> _loadedModels = {};
  final Map<String, Future<Directory>> _modelInstalls = {};
  final Map<String, Future<void>> _modelLoads = {};
  Future<void>? _serviceInitialization;

  Future<String> translate({
    required String source,
    required String target,
    required String text,
  }) async {
    final pair = _pairs['$source-$target'];
    if (pair == null) {
      throw ArgumentError.value('$source-$target', 'languagePair');
    }

    final modelDirectory = await _ensureInstalled(pair);
    await (_serviceInitialization ??=
        MarianTranslator.initializeServiceAsync());
    await _ensureLoaded(pair, modelDirectory);

    final translations = await MarianTranslator.translateMultipleAsync([
      text,
    ], pair.id);
    if (translations.length != 1) {
      throw StateError('The translation model returned no result.');
    }
    return translations.single;
  }

  Future<Directory> _ensureInstalled(_TranslationModelPair pair) async {
    final supportDirectory = await getApplicationSupportDirectory();
    final modelRoot = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}translation_models',
    );
    final destination = Directory(
      '${modelRoot.path}${Platform.pathSeparator}${pair.id}',
    );
    final modelFile = File(
      '${destination.path}${Platform.pathSeparator}${pair.modelFile}',
    );
    final vocabularyFile = File(
      '${destination.path}${Platform.pathSeparator}${pair.vocabularyFile}',
    );
    if (await modelFile.exists() &&
        await vocabularyFile.exists() &&
        await modelFile.length() > 0 &&
        await vocabularyFile.length() > 0) {
      return destination;
    }

    final existingInstall = _modelInstalls[pair.id];
    if (existingInstall != null) return existingInstall;

    final install = _downloadAndInstall(pair, modelRoot, destination);
    _modelInstalls[pair.id] = install;
    try {
      return await install;
    } finally {
      _modelInstalls.remove(pair.id);
    }
  }

  Future<Directory> _downloadAndInstall(
    _TranslationModelPair pair,
    Directory modelRoot,
    Directory destination,
  ) async {
    await modelRoot.create(recursive: true);
    final temporaryDirectory = await modelRoot.createTemp('.${pair.id}-');
    try {
      final asset = await _getReleaseAsset(pair.assetName);
      final archiveFile = File(
        '${temporaryDirectory.path}${Platform.pathSeparator}download.zip',
      );
      await _downloadAsset(asset, archiveFile);
      await _extractModelArchive(archiveFile, temporaryDirectory, pair);
      await archiveFile.delete();

      if (await destination.exists()) {
        await destination.delete(recursive: true);
      }
      return await temporaryDirectory.rename(destination.path);
    } catch (_) {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
      rethrow;
    }
  }

  Future<_ReleaseAsset> _getReleaseAsset(String assetName) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await client.getUrl(Uri.parse(_releaseApi));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'ReadCon');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'GitHub Releases returned HTTP ${response.statusCode}.',
          uri: Uri.parse(_releaseApi),
        );
      }

      final release = jsonDecode(
        await response.transform(utf8.decoder).join(),
      ) as Map<String, dynamic>;
      final assets = release['assets'];
      if (assets is! List) {
        throw const FormatException('GitHub Release has no asset list.');
      }
      final matches = assets.whereType<Map<String, dynamic>>().where(
        (asset) => asset['name'] == assetName,
      );
      if (matches.length != 1) {
        throw StateError('The latest GitHub Release has no unique $assetName.');
      }

      final asset = matches.single;
      final url = Uri.tryParse(asset['browser_download_url'] as String? ?? '');
      final digest = asset['digest'] as String?;
      final size = asset['size'];
      if (url == null ||
          url.scheme != 'https' ||
          url.host != 'github.com' ||
          !url.path.startsWith('/danihmorais/ReadCon/releases/download/') ||
          digest == null ||
          !RegExp(r'^sha256:[0-9a-fA-F]{64}$').hasMatch(digest) ||
          size is! int ||
          size <= 0 ||
          size > _maxAssetSize) {
        throw const FormatException(
          'The GitHub model asset has invalid URL, digest, or size metadata.',
        );
      }
      return _ReleaseAsset(url, digest.substring(7).toLowerCase(), size);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _downloadAsset(_ReleaseAsset asset, File destination) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 30);
    final digestSink = _DigestSink();
    final hashSink = sha256.startChunkedConversion(digestSink);
    final output = destination.openWrite();
    var bytesReceived = 0;
    try {
      final request = await client.getUrl(asset.url);
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/octet-stream')
        ..set(HttpHeaders.userAgentHeader, 'ReadCon');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'GitHub model download returned HTTP ${response.statusCode}.',
          uri: asset.url,
        );
      }
      if (response.contentLength >= 0 && response.contentLength != asset.size) {
        await response.drain<void>();
        throw const FormatException('GitHub model asset size does not match.');
      }

      await for (final chunk in response) {
        bytesReceived += chunk.length;
        if (bytesReceived > asset.size || bytesReceived > _maxAssetSize) {
          throw const FormatException(
            'GitHub model asset exceeds its size limit.',
          );
        }
        hashSink.add(chunk);
        output.add(chunk);
      }
    } finally {
      try {
        hashSink.close();
        await output.close();
      } finally {
        client.close(force: true);
      }
    }
    if (bytesReceived != asset.size ||
        digestSink.digest?.toString() != asset.sha256) {
      throw const FormatException(
        'GitHub model asset failed its SHA-256 integrity check.',
      );
    }
  }

  Future<void> _extractModelArchive(
    File archiveFile,
    Directory temporaryDirectory,
    _TranslationModelPair pair,
  ) async {
    final archive = ZipDecoder().decodeBytes(
      await archiveFile.readAsBytes(),
      verify: true,
    );
    final expectedFiles = <String>{
      pair.modelFile,
      pair.vocabularyFile,
      'LICENSE-MPL-2.0.txt',
      'MODEL_INFO.txt',
    };
    if (archive.length != expectedFiles.length) {
      throw const FormatException('GitHub model archive has unexpected files.');
    }

    for (final entry in archive) {
      if (!entry.isFile ||
          entry.name.contains('/') ||
          entry.name.contains(r'\') ||
          !expectedFiles.remove(entry.name)) {
        throw const FormatException(
          'GitHub model archive has an invalid entry.',
        );
      }
      final maxEntrySize = switch (entry.name) {
        var name when name == pair.modelFile => _maxModelFileSize,
        var name when name == pair.vocabularyFile => 5 * 1024 * 1024,
        'LICENSE-MPL-2.0.txt' => 128 * 1024,
        'MODEL_INFO.txt' => 16 * 1024,
        _ => 0,
      };
      if (entry.size <= 0 || entry.size > maxEntrySize) {
        throw const FormatException('GitHub model file has an invalid size.');
      }
      final contents = entry.readBytes();
      if (contents == null || contents.length != entry.size) {
        throw const FormatException('GitHub model archive is incomplete.');
      }
      await File(
        '${temporaryDirectory.path}${Platform.pathSeparator}${entry.name}',
      ).writeAsBytes(contents, flush: true);
    }
    if (expectedFiles.isNotEmpty) {
      throw const FormatException(
        'GitHub model archive is missing required files.',
      );
    }
  }

  Future<void> _ensureLoaded(
    _TranslationModelPair pair,
    Directory modelDirectory,
  ) async {
    if (_loadedModels.contains(pair.id)) return;
    final existingLoad = _modelLoads[pair.id];
    if (existingLoad != null) {
      await existingLoad;
      return;
    }

    final load = _loadModel(pair, modelDirectory);
    _modelLoads[pair.id] = load;
    try {
      await load;
      _loadedModels.add(pair.id);
    } finally {
      _modelLoads.remove(pair.id);
    }
  }

  Future<void> _loadModel(
    _TranslationModelPair pair,
    Directory modelDirectory,
  ) {
    String pathFor(String fileName) {
      final path = '${modelDirectory.path}${Platform.pathSeparator}$fileName';
      return "'${path.replaceAll("'", "''")}'";
    }

    final vocabularyPath = pathFor(pair.vocabularyFile);
    final config =
        '''
models:
  - ${pathFor(pair.modelFile)}
vocabs:
  - $vocabularyPath
  - $vocabularyPath
beam-size: 1
normalize: 1.0
word-penalty: 0
max-length-break: 128
mini-batch-words: 1024
max-length-factor: 2.0
skip-cost: true
cpu-threads: 1
quiet: true
quiet-translation: true
gemm-precision: int8shiftAlphaAll
alignment: soft
''';
    return MarianTranslator.loadModelAsync(config, pair.id);
  }
}

class _TranslationModelPair {
  const _TranslationModelPair({
    required this.id,
    required this.assetName,
    required this.modelFile,
    required this.vocabularyFile,
  });

  final String id;
  final String assetName;
  final String modelFile;
  final String vocabularyFile;
}

class _ReleaseAsset {
  const _ReleaseAsset(this.url, this.sha256, this.size);

  final Uri url;
  final String sha256;
  final int size;
}

class _DigestSink implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest value) => digest = value;

  @override
  void close() {}
}
