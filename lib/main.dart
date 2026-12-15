import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:pdf_manipulator/pdf_manipulator.dart' as pdfm;

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unseal/unseal.dart' as unseal;
import 'package:xml/xml.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

const googleDriveWebClientId = '1079674733533-4aj1p6q89og76hk845nbl09lb75d8eke.apps.googleusercontent.com';

final readingNotifications = FlutterLocalNotificationsPlugin();
Future<void>? _notificationsInitFuture;

Future<void> _ensureNotificationsInitialized() {
  return _notificationsInitFuture ??= _initializeNotifications();
}

Future<void> _initializeNotifications() async {
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    await readingNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }
}

class ReadConTts {
  static const MethodChannel _channel = MethodChannel('app.readcon.reader/tts');

  Future<void> setSpeechRate(double rate) async {
    try {
      await _channel.invokeMethod<dynamic>('setSpeechRate', rate);
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> awaitSpeakCompletion(bool awaitCompletion) async {
    try {
      await _channel.invokeMethod<dynamic>('awaitSpeakCompletion', awaitCompletion);
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> speak(String text) async {
    try {
      await _channel.invokeMethod<dynamic>('speak', text);
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<dynamic>('stop');
    } on MissingPluginException {
      // Ignored in tests or unsupported platforms.
    }
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReadConApp());
  unawaited(_ensureNotificationsInitialized());
}

class PdfHighlightBox {
  PdfHighlightBox({required this.page, required this.pageWidth, required this.pageHeight, required this.left, required this.bottom, required this.right, required this.top});
  final int page;
  final double pageWidth, pageHeight, left, bottom, right, top;
  Map<String, dynamic> toJson() => {'page': page, 'pageWidth': pageWidth, 'pageHeight': pageHeight, 'left': left, 'bottom': bottom, 'right': right, 'top': top};
  factory PdfHighlightBox.fromJson(Map<String, dynamic> j) => PdfHighlightBox(page: j['page'], pageWidth: (j['pageWidth'] as num).toDouble(), pageHeight: (j['pageHeight'] as num).toDouble(), left: (j['left'] as num).toDouble(), bottom: (j['bottom'] as num).toDouble(), right: (j['right'] as num).toDouble(), top: (j['top'] as num).toDouble());
}

class BookHighlight {
  BookHighlight({required this.start, required this.end, required this.quote, this.color = 0xffffeb3b, this.note = '', List<PdfHighlightBox>? pdfBoxes}) : pdfBoxes = pdfBoxes ?? [];
  final int start, end;
  final String quote;
  int color;
  String note;
  final List<PdfHighlightBox> pdfBoxes;
  Map<String, dynamic> toJson() => {'start': start, 'end': end, 'quote': quote, 'color': color, 'note': note, 'pdfBoxes': pdfBoxes.map((e) => e.toJson()).toList()};
  factory BookHighlight.fromJson(Map<String, dynamic> j) => BookHighlight(start: j['start'] ?? 0, end: j['end'] ?? 0, quote: j['quote'] ?? '', color: j['color'] ?? 0xffffeb3b, note: j['note'] ?? '', pdfBoxes: (j['pdfBoxes'] as List? ?? []).map((e) => PdfHighlightBox.fromJson(Map<String, dynamic>.from(e))).toList());
}

class BookImage {
  BookImage({required this.name, required this.page, required this.x, required this.y, required this.width, required this.height, required this.data});
  final String name, data;
  final int page;
  final double x, y, width, height;
  Map<String, dynamic> toJson() => {'name': name, 'page': page, 'x': x, 'y': y, 'width': width, 'height': height, 'data': data};
  factory BookImage.fromJson(Map<String, dynamic> j) => BookImage(name: j['name'] ?? 'Imagem', page: j['page'], x: (j['x'] as num).toDouble(), y: (j['y'] as num).toDouble(), width: (j['width'] as num).toDouble(), height: (j['height'] as num).toDouble(), data: j['data']);
}

class BookTextAnnotation {
  BookTextAnnotation({
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.x,
    required this.y,
    required this.width,
    required this.fontSize,
    required this.text,
    this.color = 0xff202020,
  });

  final int page;
  final double pageWidth, pageHeight, x, y, width, fontSize;
  final String text;
  final int color;

  Map<String, dynamic> toJson() => {
    'page': page,
    'pageWidth': pageWidth,
    'pageHeight': pageHeight,
    'x': x,
    'y': y,
    'width': width,
    'fontSize': fontSize,
    'text': text,
    'color': color,
  };

  factory BookTextAnnotation.fromJson(Map<String, dynamic> json) => BookTextAnnotation(
    page: (json['page'] as num).toInt(),
    pageWidth: (json['pageWidth'] as num).toDouble(),
    pageHeight: (json['pageHeight'] as num).toDouble(),
    x: (json['x'] as num).toDouble(),
    y: (json['y'] as num).toDouble(),
    width: (json['width'] as num).toDouble(),
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18,
    text: (json['text'] ?? '').toString(),
    color: (json['color'] as num?)?.toInt() ?? 0xff202020,
  );
}

class _DriveResponse {
  const _DriveResponse(this.statusCode, this.body, this.etag, this.location);
  final int statusCode;
  final Uint8List body;
  final String? etag;
  final String? location;
  String get text => utf8.decode(body, allowMalformed: true);
}

class BookFlashcard {
  BookFlashcard({required this.front, required this.back});
  String front, back;
  Map<String,dynamic> toJson()=>{'front':front,'back':back};
  factory BookFlashcard.fromJson(Map<String,dynamic> j)=>BookFlashcard(front:j['front'],back:j['back']);
}

class InkStroke {
  InkStroke({required this.page, required this.points, this.color=0x66ffeb3b, this.width=23});
  final int page;
  final List<Offset> points;
  final int color;
  final double width;
  Map<String,dynamic> toJson()=>{'page':page,'color':color,'width':width,'points':points.map((p)=>[p.dx,p.dy]).toList()};
  factory InkStroke.fromJson(Map<String,dynamic> j)=>InkStroke(page:j['page'],color:j['color']??0x66ffeb3b,width:(j['width'] as num?)?.toDouble()??23,points:(j['points'] as List).map((p)=>Offset((p[0] as num).toDouble(),(p[1] as num).toDouble())).toList());
}

class Book {
  Book({required this.name, required this.ext, required this.data, this.progress = 0, this.note = '', List<BookHighlight>? highlights, List<BookFlashcard>? flashcards, List<InkStroke>? inkStrokes, String? pdfOriginalData, List<BookImage>? images, List<BookTextAnnotation>? textAnnotations}) : highlights = highlights ?? [], flashcards = flashcards ?? [], inkStrokes = inkStrokes ?? [], pdfOriginalData = pdfOriginalData ?? (ext == 'pdf' ? data : null), images = images ?? [], textAnnotations = textAnnotations ?? [];
  String name, ext, data, note;
  String? pdfOriginalData;
  double progress;
  final List<BookHighlight> highlights;
  final List<BookFlashcard> flashcards;
  final List<InkStroke> inkStrokes;
  final List<BookImage> images;
  final List<BookTextAnnotation> textAnnotations;
  Map<String, dynamic> toJson() => {'name': name, 'ext': ext, 'data': data, 'pdfOriginalData': pdfOriginalData, 'images': images.map((e) => e.toJson()).toList(), 'textAnnotations': textAnnotations.map((e) => e.toJson()).toList(), 'progress': progress, 'note': note, 'highlights': highlights.map((h) => h.toJson()).toList(), 'flashcards': flashcards.map((c) => c.toJson()).toList(), 'inkStrokes': inkStrokes.map((s) => s.toJson()).toList()};
  factory Book.fromJson(Map<String, dynamic> j) => Book(name: j['name'], ext: j['ext'], data: j['data'], pdfOriginalData: j['pdfOriginalData'], images: (j['images'] as List? ?? []).map((e) => BookImage.fromJson(Map<String, dynamic>.from(e))).toList(), textAnnotations: (j['textAnnotations'] as List? ?? []).map((e) => BookTextAnnotation.fromJson(Map<String, dynamic>.from(e))).toList(), progress: (j['progress'] as num?)?.toDouble() ?? 0, note: j['note'] ?? '', highlights: (j['highlights'] as List? ?? []).map((h) => BookHighlight.fromJson(Map<String, dynamic>.from(h))).toList(), flashcards: (j['flashcards'] as List? ?? []).map((c) => BookFlashcard.fromJson(Map<String, dynamic>.from(c))).toList(), inkStrokes: (j['inkStrokes'] as List? ?? []).map((s) => InkStroke.fromJson(Map<String, dynamic>.from(s))).toList());
}

class ReadConApp extends StatefulWidget {
  const ReadConApp({super.key});
  @override State<ReadConApp> createState() => _ReadConAppState();
}
class _ReadConAppState extends State<ReadConApp> {
  bool dark = false;
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'ReadCon',
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff185d9b), brightness: dark ? Brightness.dark : Brightness.light), useMaterial3: true, scaffoldBackgroundColor: dark ? const Color(0xff111827) : const Color(0xfff5f8fc)),
    home: LibraryPage(onTheme: () => setState(() => dark = !dark), dark: dark));
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.onTheme, required this.dark});
  final VoidCallback onTheme; final bool dark;
  @override State<LibraryPage> createState() => _LibraryPageState();
}
class _LibraryPageState extends State<LibraryPage> {
  final List<Book> books = []; final List<String> catalogs=[]; final Set<String> readingDays={}; final GoogleSignIn googleSignIn = GoogleSignIn.instance; String? initializedGoogleClientId; GoogleSignInAccount? cachedGoogleAccount; bool loading = true; bool syncingGoogleDrive = false; bool checkingUpdates = false; Timer? googleDriveDebounce; int tab = 0; int dailyGoal = 20; int minutes = 0; String searchQuery='';
  @override void initState() { super.initState(); _load(); }
  @override void dispose() { googleDriveDebounce?.cancel(); super.dispose(); }
  Future<void> _load() async {
    SharedPreferences? p;
    final loadedBooks = <Book>[];
    final loadedCatalogs = <String>[];
    final loadedReadingDays = <String>{};
    var loadedMinutes = 0;
    var loadedGoal = 20;
    try {
      p = await SharedPreferences.getInstance();
      final list = p.getStringList('books') ?? [];
      for (final item in list) {
        try {
          loadedBooks.add(Book.fromJson(jsonDecode(item) as Map<String, dynamic>));
        } catch (_) {}
      }
      loadedCatalogs.addAll(p.getStringList('catalogs') ?? []);
      loadedReadingDays.addAll(p.getStringList('readingDays') ?? []);
      loadedMinutes = p.getInt('minutes') ?? 0;
      loadedGoal = p.getInt('goal') ?? 20;
    } catch (e) {
      debugPrint('Failed to load library preferences: $e');
    }
    if (!mounted) return;
    setState(() {
      books.addAll(loadedBooks);
      catalogs.addAll(loadedCatalogs);
      readingDays.addAll(loadedReadingDays);
      minutes = loadedMinutes;
      dailyGoal = loadedGoal;
      loading = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _checkForUpdates(automatic: true);
      if (p?.getBool('readcon_google_drive_linked') ?? false) {
        _syncGoogleDrive(interactiveAuth: false);
      }
    });
  }
  Future<void> _checkForUpdates({bool automatic = false}) async {
    if (checkingUpdates || !mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final lastCheck = prefs.getInt('readcon_update_last_check_ms') ?? 0;
    if (automatic && now.millisecondsSinceEpoch - lastCheck < const Duration(hours: 24).inMilliseconds) {
      return;
    }

    setState(() => checkingUpdates = true);
    HttpClient? client;
    try {
      final installed = await PackageInfo.fromPlatform();
      client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      final uri = Uri.https('api.github.com', '/repos/danihmorais/ReadCon/releases/latest');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'ReadCon-Android');
      request.headers.set('X-GitHub-Api-Version', '2026-03-10');
      final response = await request.close().timeout(const Duration(seconds: 12));

      if (response.statusCode == HttpStatus.notFound) {
        await prefs.setInt('readcon_update_last_check_ms', now.millisecondsSinceEpoch);
        if (!automatic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Ainda não há versões publicadas na página de Releases do ReadCon no GitHub.')),
          );
        }
        return;
      }
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('O GitHub respondeu com HTTP ${response.statusCode}.');
      }
      if (response.contentLength > 1024 * 1024) {
        throw const FormatException('A resposta do GitHub excedeu o tamanho esperado.');
      }

      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 12));
      final release = jsonDecode(body);
      if (release is! Map<String, dynamic>) {
        throw const FormatException('O GitHub retornou dados de versão inválidos.');
      }

      await prefs.setInt('readcon_update_last_check_ms', now.millisecondsSinceEpoch);
      final latestVersion = (release['tag_name'] ?? '').toString().trim();
      if (latestVersion.isEmpty) {
        throw const FormatException('A Release não informa uma tag de versão.');
      }

      final comparison = compareSemanticVersions(installed.version, latestVersion);
      if (comparison >= 0) {
        if (!automatic && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('O ReadCon está atualizado. Versão instalada: ${installed.version}.')),
          );
        }
        return;
      }

      final alreadyNotified = prefs.getString('readcon_update_notified_tag') == latestVersion;
      if (automatic && alreadyNotified) return;
      await prefs.setString('readcon_update_notified_tag', latestVersion);
      if (!mounted) return;
      await _showAvailableUpdate(
        release: release,
        installedVersion: installed.version,
        latestVersion: latestVersion,
      );
    } catch (e) {
      if (!automatic && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível verificar atualizações no GitHub: $e')),
        );
      }
    } finally {
      client?.close(force: true);
      if (mounted) setState(() => checkingUpdates = false);
    }
  }

  Uri? _validGitHubReleaseUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'github.com' ||
        !uri.path.startsWith('/danihmorais/ReadCon/releases/')) {
      return null;
    }
    return uri;
  }

  Future<void> _openGitHubReleaseUrl(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível abrir o link do GitHub.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível abrir o link do GitHub: $e')),
        );
      }
    }
  }

  Future<void> _showAvailableUpdate({
    required Map<String, dynamic> release,
    required String installedVersion,
    required String latestVersion,
  }) async {
    final releaseUrl = _validGitHubReleaseUrl(release['html_url']?.toString()) ??
        Uri.https('github.com', '/danihmorais/ReadCon/releases/latest');
    final assets = (release['assets'] as List? ?? const [])
        .whereType<Map>()
        .map((asset) => Map<String, dynamic>.from(asset))
        .where((asset) => (asset['name']?.toString() ?? '').toLowerCase().endsWith('.apk'))
        .toList();
    final apkUrl = assets.length == 1
        ? _validGitHubReleaseUrl(assets.single['browser_download_url']?.toString())
        : null;
    final title = (release['name']?.toString().trim().isNotEmpty ?? false)
        ? release['name'].toString().trim()
        : latestVersion;
    final notes = (release['body'] ?? '').toString().trim();
    final publishedAt = DateTime.tryParse((release['published_at'] ?? '').toString());
    final localPublishedAt = publishedAt?.toLocal();
    final publishedLabel = localPublishedAt == null
        ? ''
        : 'Publicada em ${localPublishedAt.year.toString().padLeft(4, '0')}-'
            '${localPublishedAt.month.toString().padLeft(2, '0')}-'
            '${localPublishedAt.day.toString().padLeft(2, '0')}';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.system_update_alt),
          const SizedBox(width: 10),
          const Expanded(child: Text('Nova versão disponível')),
        ]),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text('Instalada: $installedVersion  ·  Disponível: $latestVersion'),
              if (publishedLabel.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(publishedLabel, style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 16),
              Text('Novidades', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              SelectableText(notes.isEmpty ? 'Consulte a página da versão no GitHub para ver os detalhes.' : notes),
              const SizedBox(height: 12),
              Text(
                apkUrl == null
                    ? 'O APK não está anexado como arquivo único. Abra a página da versão para consultar os arquivos disponíveis.'
                    : 'O download será aberto no navegador. Depois, confirme a instalação do APK no Android.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Depois'),
          ),
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openGitHubReleaseUrl(releaseUrl);
            },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Ver Release'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(dialogContext);
              _openGitHubReleaseUrl(apkUrl ?? releaseUrl);
            },
            icon: Icon(apkUrl == null ? Icons.download_outlined : Icons.download),
            label: Text(apkUrl == null ? 'Abrir download' : 'Baixar APK'),
          ),
        ],
      ),
    );
  }

  Future<void> _save({bool scheduleSync = true}) async { final p = await SharedPreferences.getInstance(); await p.setStringList('books', books.map((e) => jsonEncode(e.toJson())).toList()); await p.setStringList('catalogs', catalogs); await p.setStringList('readingDays', readingDays.toList()); await p.setInt('minutes', minutes); await p.setInt('goal', dailyGoal); final revision = (p.getInt('readcon_local_revision') ?? 0) + 1; await p.setInt('readcon_local_revision', revision); if (scheduleSync) _scheduleGoogleDriveSync(p); }
  Future<void> _import() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['txt','md','html','htm','epub','pdf','cbz','mobi','azw','azw3','fb2','docx','odt','rtf']);
    for (final f in files) { final ext = (f.extension ?? '').toLowerCase(); if (!['txt','md','html','htm','epub','pdf','cbz','mobi','azw','azw3','fb2','docx','odt','rtf'].contains(ext)) continue; final bytes = await f.readAsBytes(); if (bytes.length > 8 * 1024 * 1024) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${f.name}: limite local de 8 MB'))); continue; }
      var outputExt = ext; var outputBytes = bytes; var outputName = f.name;
      if (['mobi','azw','azw3','fb2','docx','odt','rtf'].contains(ext)) {
        try {
          final parsed = await unseal.Unseal.read(bytes);
          final extracted = parsed.files.html.map((file) => file.plainText).where((value) => value.trim().isNotEmpty).join('\n\n');
          if (extracted.isEmpty) throw const FormatException('O arquivo não contém texto que possa ser convertido.');
          outputBytes = _makeEpub(f.name.replaceFirst(RegExp(r'\.[^.]+$'), ''), extracted);
          outputExt = 'epub'; outputName = f.name.replaceFirst(RegExp(r'\.[^.]+$'), '.epub');
        } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível converter ${f.name}: $e'))); continue; }
      }
      var text = '';
      if (['txt','md','html','htm'].contains(outputExt)) text = utf8.decode(outputBytes, allowMalformed: true);
      if (outputExt == 'epub') { try { final zip = ZipDecoder().decodeBytes(outputBytes); final html = zip.files.where((e) => e.isFile && (e.name.endsWith('.xhtml') || e.name.endsWith('.html'))).toList(); text = html.map((e) => utf8.decode(e.content as List<int>, allowMalformed: true)).join('\n'); } catch (_) {} }
      if (['html','htm','epub'].contains(outputExt)) text = text.replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), ' ').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim();
      setState(() => books.add(Book(name: outputName, ext: outputExt, data: base64Encode(outputBytes))));
    }
    await _save();
  }
  Uint8List _makeEpub(String title, String text) {
    final escaped = text.split(RegExp(r'\n+')).map((line) => '<p>${line.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')}</p>').join();
    final archive = Archive();
    void add(String path, String value) { final bytes = utf8.encode(value); archive.addFile(ArchiveFile(path, bytes.length, bytes)); }
    final mime = utf8.encode('application/epub+zip'); archive.addFile(ArchiveFile.noCompress('mimetype', mime.length, mime));
    add('META-INF/container.xml', '<?xml version="1.0"?><container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>');
    add('OEBPS/content.opf', '<?xml version="1.0" encoding="UTF-8"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:identifier id="bookid">readcon-${DateTime.now().millisecondsSinceEpoch}</dc:identifier><dc:title>${title.replaceAll('&','&amp;').replaceAll('<','&lt;')}</dc:title><dc:language>pt</dc:language></metadata><manifest><item id="chapter" href="chapter.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="chapter"/></spine></package>');
    add('OEBPS/chapter.xhtml', '<?xml version="1.0" encoding="UTF-8"?><html xmlns="http://www.w3.org/1999/xhtml"><head><title>$title</title><meta charset="utf-8"/></head><body><h1>$title</h1>$escaped</body></html>');
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }
  void _open(Book b) { Navigator.push(context, MaterialPageRoute(builder: (_) => ReaderPage(book: b, onSave: _save, onMinute: () { setState(() { minutes++; readingDays.add(DateTime.now().toIso8601String().substring(0,10)); }); _save(); }))).then((_) => setState(() {})); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(mainAxisSize: MainAxisSize.min, children: [ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/readcon_logo.webp', width: 38, height: 38, fit: BoxFit.cover)), const SizedBox(width: 10), const Text('ReadCon', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w700, letterSpacing: -1))]), actions: [IconButton(tooltip: 'Pesquisar todas as marcações e notas', onPressed: _searchAnnotations, icon: const Icon(Icons.manage_search)), IconButton(tooltip:'Estatísticas',onPressed:_stats,icon:const Icon(Icons.insights_outlined)),PopupMenuButton<String>(tooltip: 'Cópias, sincronização e atualizações', onSelected: (v) {
        if (v == 'updates') {
          _checkForUpdates();
        } else if (v == 'backup') {
          _backup();
        } else if (v == 'restore') {
          _restore();
        } else if (v == 'remind') {
          _reminder();
        } else if (v == 'cancelReminder') {
          _cancelReminder();
        } else if (v == 'drive-sync') {
          _syncGoogleDrive();
        }
      }, itemBuilder: (_) => [PopupMenuItem(value: 'updates', child: Row(children: [Icon(checkingUpdates ? Icons.sync : Icons.system_update_alt), const SizedBox(width: 10), Text(checkingUpdates ? 'Verificando atualizações…' : 'Verificar atualizações')])), const PopupMenuDivider(), const PopupMenuItem(value: 'backup', child: Text('Exportar cópia')), PopupMenuItem(value: 'restore', child: Text('Restaurar cópia')), PopupMenuDivider(), PopupMenuItem(value: 'drive-sync', child: Text('Sincronizar Google Drive')),  PopupMenuDivider(), PopupMenuItem(value:'remind',child:Text('Definir lembrete diário')),PopupMenuItem(value:'cancelReminder',child:Text('Desativar lembrete'))]), IconButton(tooltip: 'Tema', onPressed: widget.onTheme, icon: Icon(widget.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined)), IconButton(tooltip: 'Meta diária', onPressed: _goal, icon: const Icon(Icons.track_changes))]),
    body: loading ? const Center(child: CircularProgressIndicator()) : tab == 0 ? _library() : _discover(),
    bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i), destinations: const [NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Biblioteca'), NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Descobrir')]),
    floatingActionButton: FloatingActionButton.extended(onPressed: _import, icon: const Icon(Icons.add), label: const Text('Importar')));
  Widget _library() => ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 100), children: [
    Text('Seu próximo capítulo começa aqui.', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)), const SizedBox(height: 6), Text('$minutes min lidos hoje  ·  Meta: $dailyGoal min', style: Theme.of(context).textTheme.bodyMedium), const SizedBox(height: 12), LinearProgressIndicator(value: (minutes / dailyGoal).clamp(0,1), minHeight: 5, borderRadius: BorderRadius.circular(8)), const SizedBox(height: 28),
    TextField(onChanged:(v)=>setState(()=>searchQuery=v.toLowerCase()),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Buscar na biblioteca',border:OutlineInputBorder())),const SizedBox(height:12),
    Row(children: [Text('Minha biblioteca', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)), const Spacer(), Text('${books.length} livros')]), const SizedBox(height: 14),
    if (books.isEmpty) _empty() else ...books.where((b)=>b.name.toLowerCase().contains(searchQuery)).map((b) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(leading: Container(width: 48,height: 58,decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer,borderRadius: BorderRadius.circular(8)),child: Icon(_icon(b.ext),color: Theme.of(context).colorScheme.primary)),title: Text(b.name,maxLines: 2,overflow: TextOverflow.ellipsis,style: const TextStyle(fontWeight: FontWeight.w600)),subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start,children:[Text('${b.ext.toUpperCase()}  ·  ${(b.progress*100).round()}% lido'),const SizedBox(height:5),LinearProgressIndicator(value:b.progress,minHeight:3)]),isThreeLine:true,trailing: IconButton(icon: const Icon(Icons.more_vert),onPressed:()=>_bookMenu(b)),onTap:()=>_open(b))))]);
  Widget _empty() => Container(padding: const EdgeInsets.all(28),decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18)),child: Column(children:[const Icon(Icons.auto_stories_outlined,size:48),const SizedBox(height:12),const Text('Sua estante está esperando',style:TextStyle(fontSize:18,fontWeight:FontWeight.w600)),const SizedBox(height:8),const Text('Importe EPUB, PDF, CBZ, TXT, Markdown ou HTML para começar.',textAlign:TextAlign.center),const SizedBox(height:14),OutlinedButton.icon(onPressed:_import,icon:const Icon(Icons.folder_open),label:const Text('Escolher arquivos'))]));
  Widget _discover() => ListView(padding: const EdgeInsets.all(22),children:[Text('Descobrir',style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),const SizedBox(height:16),const Card(child:ListTile(leading:Icon(Icons.language),title:Text('Leitor web'),subtitle:Text('Salve artigos e capítulos como HTML para ler offline.'))),FilledButton.icon(onPressed:_addUrl,icon:const Icon(Icons.link),label:const Text('Salvar artigo por URL')),const SizedBox(height:18),Text('Catálogos OPDS',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:8),FilledButton.tonalIcon(onPressed:_addCatalog,icon:const Icon(Icons.add),label:const Text('Adicionar catálogo')), ...catalogs.map((url)=>Card(child:ListTile(leading:const Icon(Icons.rss_feed),title:Text(url,maxLines:1,overflow:TextOverflow.ellipsis),onTap:()=>_openCatalog(url),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:(){setState(()=>catalogs.remove(url));_save();}))))]);
  Future<void> _addUrl() async { final c=TextEditingController(); await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Salvar artigo'),content:TextField(controller:c,decoration:const InputDecoration(hintText:'https://…')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d),child:const Text('Salvar'))])); if(c.text.trim().isEmpty)return; try { final uri=Uri.parse(c.text.trim()); if(!['https','http'].contains(uri.scheme)||uri.host.isEmpty)throw const FormatException('Informe uma URL HTTP ou HTTPS.'); final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('O servidor respondeu ${response.statusCode}.'); final html=await response.transform(utf8.decoder).join(); client.close(); final title=RegExp(r'<title[^>]*>([\s\S]*?)</title>',caseSensitive:false).firstMatch(html)?.group(1)?.replaceAll(RegExp(r'<[^>]+>'),' ').trim()??uri.host; setState(()=>books.add(Book(name:title.isEmpty?uri.host:title,ext:'html',data:base64Encode(utf8.encode(html))))); await _save(); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Artigo salvo para leitura offline.'))); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível salvar o artigo: $e'))); } }
  Future<void> _addCatalog() async { final c=TextEditingController(); await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Adicionar catálogo OPDS'),content:TextField(controller:c,keyboardType:TextInputType.url,decoration:const InputDecoration(hintText:'https://exemplo.org/catalog.atom')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d),child:const Text('Adicionar'))])); final url=c.text.trim(); if(url.isEmpty)return; if(!catalogs.contains(url)){setState(()=>catalogs.add(url));await _save();} await _openCatalog(url); }
  Future<void> _openCatalog(String raw) async { try { final uri=Uri.parse(raw); final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('Resposta ${response.statusCode}'); final xml=XmlDocument.parse(await response.transform(utf8.decoder).join()); client.close(); final entries=xml.findAllElements('entry').map((entry){final titles=entry.findElements('title'); final title=titles.isEmpty?'Livro':titles.first.innerText.trim(); final links=entry.findElements('link').toList(); final acquisitions=links.where((e)=>(e.getAttribute('rel')??'').contains('acquisition')).toList(); final link=acquisitions.isNotEmpty?acquisitions.first.getAttribute('href'):links.isNotEmpty?links.first.getAttribute('href'):null; return (title:title,href:link);}).where((e)=>e.href!=null).toList(); if(!mounted)return; await showModalBottomSheet<void>(context:context,isScrollControlled:true,builder:(d)=>SafeArea(child:SizedBox(height:MediaQuery.sizeOf(d).height*.75,child:ListView(children:[ListTile(title:Text('Livros · ${entries.length}',style:const TextStyle(fontWeight:FontWeight.bold))),...entries.map((e)=>ListTile(title:Text(e.title),trailing:const Icon(Icons.download_outlined),onTap:(){Navigator.pop(d);_downloadCatalogBook(uri.resolve(e.href!),e.title);} ))])))); } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Falha ao abrir o catálogo: $e')));} }
  Future<void> _downloadCatalogBook(Uri uri,String title) async { try { final client=HttpClient(); final req=await client.getUrl(uri); req.followRedirects=true; final response=await req.close(); if(response.statusCode<200||response.statusCode>=400)throw HttpException('Resposta ${response.statusCode}'); final builder=BytesBuilder(copy:false); await for(final chunk in response) { builder.add(chunk); if(builder.length>8*1024*1024)throw const FormatException('O livro excede o limite local de 8 MB.'); } client.close(); final bytes=builder.takeBytes(); setState(()=>books.add(Book(name:'$title.epub',ext:'epub',data:base64Encode(bytes))));await _save(); } catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível baixar o livro: $e')));} }
  Map<String, dynamic> _backupPayload() => {'schema': 1, 'books': books.map((b) => b.toJson()).toList(), 'minutes': minutes, 'goal': dailyGoal, 'readingDays': readingDays.toList(), 'catalogs': catalogs};
  Future<void> _backup() async { final payload=jsonEncode(_backupPayload()); await FilePicker.saveFile(fileName:'readcon-backup.json',mimeType:'application/json',bytes:Uint8List.fromList(utf8.encode(payload))); }
  Future<void> _restore() async { final files=await FilePicker.pickFiles(type:FileType.custom,allowedExtensions:['json']); if(files.isEmpty)return; try { final data=jsonDecode(utf8.decode(await files.first.readAsBytes())) as Map<String,dynamic>; if(data['schema']!=1||data['books'] is! List)throw const FormatException('Arquivo de cópia incompatível.'); final restored=(data['books'] as List).map((v)=>Book.fromJson(Map<String,dynamic>.from(v))).toList(); if (!mounted) return; final yes=await showDialog<bool>(context:context,builder:(d)=>AlertDialog(title:const Text('Restaurar biblioteca?'),content:Text('A cópia contém ${restored.length} livros e seus marca-textos. Ela substituirá a biblioteca atual.'),actions:[TextButton(onPressed:()=>Navigator.pop(d,false),child:const Text('Cancelar')),FilledButton(onPressed:()=>Navigator.pop(d,true),child:const Text('Restaurar'))])); if (!mounted) return; if(yes==true){setState((){books..clear()..addAll(restored);minutes=data['minutes']??0;dailyGoal=data['goal']??20;readingDays..clear()..addAll((data['readingDays'] as List? ?? []).cast<String>());catalogs..clear()..addAll((data['catalogs'] as List? ?? []).cast<String>());});await _save();} } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível restaurar: $e'))); } }
  void _goal() async { final c=TextEditingController(text:'$dailyGoal'); await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Meta diária de leitura'),content:TextField(controller:c,keyboardType:TextInputType.number,decoration:const InputDecoration(suffixText:'minutos')),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:(){setState(()=>dailyGoal=int.tryParse(c.text)??20);_save();Navigator.pop(d);},child:const Text('Salvar'))])); }
  void _stats() { var streak=0; var day=DateTime.now(); if(!readingDays.contains(day.toIso8601String().substring(0,10)))day=day.subtract(const Duration(days:1)); while(readingDays.contains(day.toIso8601String().substring(0,10))){streak++;day=day.subtract(const Duration(days:1));} final highlights=books.fold<int>(0,(n,b)=>n+b.highlights.length); final cards=books.fold<int>(0,(n,b)=>n+b.flashcards.length); showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Estatísticas de leitura'),content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Tempo registrado: $minutes minutos'),Text('Sequência atual: $streak ${streak==1?'dia':'dias'}'),Text('Dias com leitura: ${readingDays.length}'),Text('Livros na biblioteca: ${books.length}'),Text('Marca-textos: $highlights'),Text('Flashcards: $cards'),const SizedBox(height:10),const Text('O tempo é contado enquanto um livro está aberto.')]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Fechar'))])); }
  Future<void> _searchAnnotations() async {
    final controller = TextEditingController();
    await showDialog<void>(context: context, builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) {
      final query = controller.text.trim().toLowerCase();
      final results = <({Book book, String kind, String content})>[];
      if (query.isNotEmpty) {
        for (final book in books) {
          if (book.note.trim().isNotEmpty && book.note.toLowerCase().contains(query)) results.add((book: book, kind: 'Nota do livro', content: book.note));
          for (final highlight in book.highlights) {
            if (highlight.quote.toLowerCase().contains(query)) results.add((book: book, kind: 'Marca-texto', content: highlight.quote));
            if (highlight.note.trim().isNotEmpty && highlight.note.toLowerCase().contains(query)) results.add((book: book, kind: 'Nota da marcação', content: highlight.note));
          }
        }
      }
      return AlertDialog(title: const Text('Pesquisar marcações e notas'), content: SizedBox(width: 520, height: 460, child: Column(children: [
        TextField(controller: controller, autofocus: true, onChanged: (_) => setDialogState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Palavra ou frase')),
        const SizedBox(height: 10),
        Expanded(child: query.isEmpty ? const Center(child: Text('Digite para pesquisar em todos os livros.')) : results.isEmpty ? const Center(child: Text('Nenhuma marcação ou nota encontrada.')) : ListView.separated(itemCount: results.length, separatorBuilder: (_, _) => const Divider(height: 1), itemBuilder: (c, i) { final result = results[i]; return ListTile(title: Text(result.book.name, maxLines: 1, overflow: TextOverflow.ellipsis), subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(result.kind, style: const TextStyle(fontWeight: FontWeight.w600)), Text(result.content, maxLines: 3, overflow: TextOverflow.ellipsis)]), onTap: () { Navigator.pop(dialogContext); _open(result.book); }); })),
      ])), actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fechar'))]);
    }));
  }

  void _scheduleGoogleDriveSync(SharedPreferences prefs) {
    if (!(prefs.getBool('readcon_google_drive_linked') ?? false) || syncingGoogleDrive) return;
    googleDriveDebounce?.cancel();
    googleDriveDebounce = Timer(const Duration(seconds: 6), () => _syncGoogleDrive(interactiveAuth: false));
  }

  Future<String> _getGoogleDriveAccessToken(String clientId, {required bool interactiveAuth}) async {
    if (initializedGoogleClientId != null && initializedGoogleClientId != clientId) {
      throw StateError('A configuração interna do Google Drive mudou. Reinicie o ReadCon.');
    }
    if (initializedGoogleClientId == null) {
      await googleSignIn.initialize(serverClientId: clientId);
      initializedGoogleClientId = clientId;
    }

    var account = cachedGoogleAccount;
    if (account == null) {
      if (interactiveAuth) {
        account = await googleSignIn.authenticate();
      } else {
        final attempt = googleSignIn.attemptLightweightAuthentication();
        if (attempt != null) account = await attempt;
      }
      cachedGoogleAccount = account;
    }
    if (account == null) {
      throw const HttpException('Toque em “Sincronizar Google Drive” e selecione sua conta Google.');
    }

    const scopes = ['https://www.googleapis.com/auth/drive.appdata'];
    var authorization = await account.authorizationClient.authorizationForScopes(scopes);
    if (authorization == null) {
      if (!interactiveAuth) {
        throw const HttpException('A autorização do Google Drive precisa ser renovada. Toque em “Sincronizar Google Drive”.');
      }
      authorization = await account.authorizationClient.authorizeScopes(scopes);
    }
    return authorization.accessToken;
  }

  Future<_DriveResponse> _googleDriveRequest(String method, Uri uri, {required String token, Uint8List? body, String contentType = 'application/json', Map<String, String> headers = const {}}) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(method, uri);
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      for (final entry in headers.entries) { request.headers.set(entry.key, entry.value); }
      if (body != null) {
        request.headers.set(HttpHeaders.contentTypeHeader, contentType);
        request.contentLength = body.length;
        request.add(body);
      }
      final response = await request.close();
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response) { builder.add(chunk); }
      return _DriveResponse(response.statusCode, builder.takeBytes(), response.headers.value('etag'), response.headers.value('location'));
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> _googleDriveJson(String method, Uri uri, String token, {Uint8List? body, String contentType = 'application/json', Map<String, String> headers = const {}}) async {
    final response = await _googleDriveRequest(method, uri, token: token, body: body, contentType: contentType, headers: headers);
    final data = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.text) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(data['error'] is Map ? data['error']['message']?.toString() ?? response.text : response.text);
    }
    return data;
  }

  Future<Map<String, dynamic>?> _findGoogleDriveBackup(String token) async {
    final uri = Uri.https('www.googleapis.com', '/drive/v3/files', {
      'q': "name = 'ReadCon-backup.json' and 'appDataFolder' in parents and trashed = false",
      'spaces': 'appDataFolder',
      'fields': 'files(id,name,modifiedTime,md5Checksum)',
      'pageSize': '1',
    });
    final data = await _googleDriveJson('GET', uri, token);
    final files = (data['files'] as List? ?? []).cast<Map<String, dynamic>>();
    return files.isEmpty ? null : files.first;
  }

  Future<Map<String, dynamic>> _uploadGoogleDriveBackup(String token, String payload, {String? fileId}) async {
    final media = Uint8List.fromList(utf8.encode(payload));
    final metadata = jsonEncode({
      if (fileId == null) 'name': 'ReadCon-backup.json',
      if (fileId == null) 'mimeType': 'application/json',
      if (fileId == null) 'parents': ['appDataFolder'],
    });
    final path = fileId == null ? '/upload/drive/v3/files' : '/upload/drive/v3/files/$fileId';
    final initUri = Uri.https('www.googleapis.com', path, {'uploadType': 'resumable', 'fields': 'id,name,modifiedTime,md5Checksum'});
    final init = await _googleDriveRequest(fileId == null ? 'POST' : 'PATCH', initUri, token: token, body: Uint8List.fromList(utf8.encode(metadata)), headers: {
      'X-Upload-Content-Type': 'application/json',
      'X-Upload-Content-Length': media.length.toString(),
    });
    if (init.statusCode < 200 || init.statusCode >= 300) throw HttpException('Não foi possível iniciar o envio ao Google Drive: ${init.text}');
    final uploadLocation = init.location;
    if (uploadLocation == null || uploadLocation.isEmpty) throw const HttpException('O Google Drive não retornou o endereço da transferência.');
    return _googleDriveJson('PUT', Uri.parse(uploadLocation), token, body: media, contentType: 'application/json', headers: {'Content-Range': 'bytes 0-${media.length - 1}/${media.length}'});
  }

  Future<String?> _chooseSyncDirection() => showDialog<String>(context: context, builder: (d) => AlertDialog(title: const Text('Duas versões foram alteradas'), content: const Text('A biblioteca local e o arquivo do Google Drive mudaram desde a última sincronização. Qual versão deseja manter?'), actions: [
    TextButton(onPressed: () => Navigator.pop(d, 'cancel'), child: const Text('Cancelar')),
    TextButton(onPressed: () => Navigator.pop(d, 'remote'), child: const Text('Usar Google Drive')),
    FilledButton(onPressed: () => Navigator.pop(d, 'local'), child: const Text('Usar biblioteca local')),
  ]));

  Future<void> _syncGoogleDrive({bool interactiveAuth = true}) async {
    if (syncingGoogleDrive) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('readcon_google_drive_client_id');
    const clientId = googleDriveWebClientId;
    setState(() => syncingGoogleDrive = true);
    try {
      final token = await _getGoogleDriveAccessToken(clientId, interactiveAuth: interactiveAuth);
      await prefs.setBool('readcon_google_drive_linked', true);
      final remoteData = await _findGoogleDriveBackup(token);
      final remoteExists = remoteData != null;
      final remoteTag = remoteData?['md5Checksum']?.toString() ?? remoteData?['modifiedTime']?.toString();
      final lastTag = prefs.getString('readcon_google_drive_checksum');
      final localRevision = prefs.getInt('readcon_local_revision') ?? 0;
      final lastRevision = prefs.getInt('readcon_google_drive_synced_revision');
      final localChanged = lastRevision == null ? books.isNotEmpty : localRevision != lastRevision;
      final remoteChanged = remoteExists && (lastTag == null || remoteTag != lastTag);
      var direction = '';
      if (remoteExists && localChanged && remoteChanged) {
        direction = await _chooseSyncDirection() ?? 'cancel';
      } else if (remoteExists && remoteChanged) {
        direction = 'remote';
      } else if (localChanged || !remoteExists) {
        direction = 'local';
      } else {
        direction = 'none';
      }
      if (direction == 'cancel') return;
      if (direction == 'none') {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Google Drive e biblioteca já estão sincronizados.')));
        return;
      }
      if (direction == 'remote') {
        final fileId = remoteData!['id']?.toString();
        if (fileId == null || fileId.isEmpty) throw const FormatException('O arquivo de backup do Google Drive não possui um identificador válido.');
        final fileUri = Uri.https('www.googleapis.com', '/drive/v3/files/$fileId', {'alt': 'media'});
        final response = await _googleDriveRequest('GET', fileUri, token: token);
        if (response.statusCode < 200 || response.statusCode >= 300) throw HttpException('Falha ao baixar a cópia do Google Drive: ${response.text}');
        final data = jsonDecode(response.text) as Map<String, dynamic>;
        if (data['schema'] != 1 || data['books'] is! List) throw const FormatException('A cópia do Google Drive não é compatível com esta versão do ReadCon.');
        final restored = (data['books'] as List).map((v) => Book.fromJson(Map<String, dynamic>.from(v))).toList();
        setState(() {
          books..clear()..addAll(restored);
          minutes = (data['minutes'] as num?)?.toInt() ?? 0;
          dailyGoal = (data['goal'] as num?)?.toInt() ?? 20;
          readingDays..clear()..addAll((data['readingDays'] as List? ?? []).cast<String>());
          catalogs..clear()..addAll((data['catalogs'] as List? ?? []).cast<String>());
        });
        await _save(scheduleSync: false);
      } else {
        final payload = jsonEncode(_backupPayload());
        final uploaded = await _uploadGoogleDriveBackup(token, payload, fileId: remoteData?['id']?.toString());
        final tag = uploaded['md5Checksum']?.toString() ?? uploaded['modifiedTime']?.toString();
        if (tag != null) await prefs.setString('readcon_google_drive_checksum', tag);
        await prefs.setInt('readcon_google_drive_synced_revision', localRevision);
      }
      if (direction == 'remote') {
        final tag = remoteData?['md5Checksum']?.toString() ?? remoteData?['modifiedTime']?.toString();
        if (tag != null) await prefs.setString('readcon_google_drive_checksum', tag);
        await prefs.setInt('readcon_google_drive_synced_revision', prefs.getInt('readcon_local_revision') ?? 0);
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(direction == 'remote' ? 'Biblioteca baixada do Google Drive.' : 'Biblioteca enviada ao Google Drive.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível sincronizar com o Google Drive: $e')));
    } finally {
      if (mounted) setState(() => syncingGoogleDrive = false);
    }
  }

  Future<void> _reminder() async { await _ensureNotificationsInitialized(); if(!mounted)return; final now=TimeOfDay.now(); final time=await showTimePicker(context:context,initialTime:now); if(time==null)return; try { final android=readingNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>(); final permitted=await android?.requestNotificationsPermission(); if(permitted==false){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Permita notificações do ReadCon nas configurações do Android.')));return;} final current=tz.TZDateTime.now(tz.local); var next=tz.TZDateTime(tz.local,current.year,current.month,current.day,time.hour,time.minute); if(!next.isAfter(current))next=next.add(const Duration(days:1)); await readingNotifications.zonedSchedule(id:4101,title:'Hora de ler',body:'Reserve alguns minutos para continuar sua leitura.',scheduledDate:next,notificationDetails:const NotificationDetails(android:AndroidNotificationDetails('readcon_reading','Lembretes de leitura',channelDescription:'Lembrete diário da sua meta de leitura',importance:Importance.defaultImportance)),androidScheduleMode:AndroidScheduleMode.inexact,matchDateTimeComponents:DateTimeComponents.time); final p=await SharedPreferences.getInstance(); await p.setString('readcon_reminder','${time.hour.toString().padLeft(2,'0')}:${time.minute.toString().padLeft(2,'0')}'); if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lembrete diário definido para ${time.format(context)}.'))); } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não foi possível definir o lembrete: $e'))); } }
  Future<void> _cancelReminder() async { await _ensureNotificationsInitialized(); await readingNotifications.cancel(id:4101); final p=await SharedPreferences.getInstance(); await p.remove('readcon_reminder'); if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Lembrete desativado.'))); }
  void _bookMenu(Book b) => showModalBottomSheet(context:context,builder:(c)=>SafeArea(child:Wrap(children:[ListTile(leading:const Icon(Icons.edit_note),title:const Text('Anotações e destaques'),onTap:(){Navigator.pop(c);_note(b);}),ListTile(leading:const Icon(Icons.style_outlined),title:Text('Estudar flashcards (${b.flashcards.length})'),onTap:(){Navigator.pop(c);Navigator.push(context,MaterialPageRoute(builder:(_)=>StudyPage(book:b,onSave:_save)));}),ListTile(leading:const Icon(Icons.delete_outline),title:const Text('Remover da biblioteca'),onTap:(){setState(()=>books.remove(b));_save();Navigator.pop(c);})])));
  void _note(Book b) async {final c=TextEditingController(text:b.note);await showDialog(context:context,builder:(d)=>AlertDialog(title:const Text('Notas do livro'),content:TextField(controller:c,maxLines:6,decoration:const InputDecoration(hintText:'Guarde uma citação, destaque ou nota…')),actions:[FilledButton(onPressed:(){b.note=c.text;_save();Navigator.pop(d);},child:const Text('Salvar'))]));}
  IconData _icon(String e) => e=='pdf'?Icons.picture_as_pdf:e=='cbz'?Icons.collections_bookmark:e=='epub'?Icons.auto_stories:Icons.description;
}

int compareSemanticVersions(String left, String right) {
  final pattern = RegExp(r'^v?(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$');
  final leftMatch = pattern.firstMatch(left.trim());
  final rightMatch = pattern.firstMatch(right.trim());
  if (leftMatch == null || rightMatch == null) {
    throw FormatException('Versão inválida. Use o formato X.Y.Z.', left);
  }

  for (var i = 1; i <= 3; i++) {
    final comparison = int.parse(leftMatch.group(i)!).compareTo(int.parse(rightMatch.group(i)!));
    if (comparison != 0) return comparison;
  }

  final leftPrerelease = leftMatch.group(4);
  final rightPrerelease = rightMatch.group(4);
  if (leftPrerelease == null && rightPrerelease == null) return 0;
  if (leftPrerelease == null) return 1;
  if (rightPrerelease == null) return -1;

  final leftParts = leftPrerelease.split('.');
  final rightParts = rightPrerelease.split('.');
  for (var i = 0; i < leftParts.length || i < rightParts.length; i++) {
    if (i >= leftParts.length) return -1;
    if (i >= rightParts.length) return 1;
    final leftPart = leftParts[i];
    final rightPart = rightParts[i];
    if (leftPart == rightPart) continue;

    final leftNumber = int.tryParse(leftPart);
    final rightNumber = int.tryParse(rightPart);
    if (leftNumber != null && rightNumber != null) {
      return leftNumber.compareTo(rightNumber);
    }
    if (leftNumber != null) return -1;
    if (rightNumber != null) return 1;
    return leftPart.compareTo(rightPart);
  }
  return 0;
}

List<int> findTextOccurrences(String source, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return const [];
  final searchable = source.toLowerCase();
  final matches = <int>[];
  var cursor = 0;
  while (cursor <= searchable.length - needle.length) {
    final position = searchable.indexOf(needle, cursor);
    if (position < 0) break;
    matches.add(position);
    cursor = position + 1;
  }
  return matches;
}

class ReaderPage extends StatefulWidget { const ReaderPage({super.key,required this.book,required this.onSave,required this.onMinute}); final Book book; final Future<void> Function() onSave; final VoidCallback onMinute; @override State<ReaderPage> createState()=>_ReaderPageState(); }
class _ReaderPageState extends State<ReaderPage> {
  double size = 19;
  bool sepia = false;
  bool stylusMode = false;
  bool insertTextMode = false;
  bool isSpeaking = false;
  int pdfRevision = 0;
  Future<void>? _pdfRebuildInFlight;
  bool _pdfRebuildRequested = false;
  final tts = ReadConTts();
  late Uint8List bytes;
  late String text;
  late List<ArchiveFile> comicPages;
  final scroll = ScrollController();
  final comicController=PageController();
  late PdfViewerController pdfController;
  late PdfTextSearcher pdfTextSearcher;
  String activeSearchQuery = '';
  List<int> textSearchMatches = [];
  int textSearchIndex = -1;
  String recognizedComicText = '';
  bool selectedTextIsOcr = false;
  bool stopReadingRequested = false;
  Timer? readingTimer;
  int? selectionStart, selectionEnd;
  int comicPageIndex = 0;
  String selectedText = '';
  List<PdfHighlightBox> selectedPdfBoxes = [];
  double speechRate = .48;
  Timer? sleepTimer;
  int? inkPointerId;
  int inkPage=0;
  List<Offset>? activeInkPoints;
  int? fingerPointerId;
  Offset? fingerDownPosition;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs){if(mounted)setState(()=>stylusMode=prefs.getBool('readcon_stylus_highlighter')??false);});
    pdfController = PdfViewerController();
    pdfTextSearcher = PdfTextSearcher(pdfController)..addListener(_onPdfSearchChanged);
    readingTimer = Timer.periodic(const Duration(minutes: 1), (_) => widget.onMinute());
    bytes = base64Decode(widget.book.data);
    text = utf8.decode(bytes, allowMalformed: true);
    comicPages = [];
    if (widget.book.ext == 'epub' || widget.book.ext == 'cbz') {
      try {
        final archive = ZipDecoder().decodeBytes(bytes);
        if (widget.book.ext == 'cbz') {
          comicPages = archive.files.where((f) => f.isFile && RegExp(r'\.(png|jpe?g|webp|gif)$', caseSensitive: false).hasMatch(f.name)).toList()..sort((a,b) => a.name.compareTo(b.name));
        } else {
          text = archive.files.where((f) => f.isFile && (f.name.endsWith('.xhtml') || f.name.endsWith('.html'))).map((f) => utf8.decode(f.content as List<int>, allowMalformed: true)).join('\n');
        }
      } catch (_) {}
    }
    text = text.replaceAll(RegExp(r'<(script|style)[^>]*>[\s\S]*?</\1>', caseSensitive: false), ' ').replaceAll(RegExp(r'<[^>]+>'), ' ').replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll(RegExp(r'\s+'), ' ').trim();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent * widget.book.progress); });
  }

  @override
  void dispose() {
    readingTimer?.cancel();
    sleepTimer?.cancel();
    pdfTextSearcher.removeListener(_onPdfSearchChanged);
    pdfTextSearcher.dispose();
    tts.stop();
    scroll.dispose();
    comicController.dispose();
    super.dispose();
  }

  void _onPdfSearchChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleStylusMode() async {
    setState(() {
      stylusMode = !stylusMode;
      if (stylusMode) insertTextMode = false;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(stylusMode
            ? 'Escrita livre ativada. Use a S Pen sobre a página; toque com o dedo para virar.'
            : 'Escrita livre desativada.'),
      ));
    }
  }

  Future<void> _toggleTextInsertionMode() async {
    setState(() {
      insertTextMode = !insertTextMode;
      if (insertTextMode) stylusMode = false;
      activeInkPoints = null;
      inkPointerId = null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('readcon_stylus_highlighter', stylusMode);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(insertTextMode
            ? 'Toque no local da página em que deseja inserir o texto.'
            : 'Inserção de texto desativada.'),
      ));
    }
  }

  Future<void> _undoInkStroke() async {
    final page = _currentInkPage(MediaQuery.sizeOf(context));
    final index = widget.book.inkStrokes.lastIndexWhere((stroke) => stroke.page == page);
    if (index < 0) return;
    final removed = widget.book.inkStrokes.removeAt(index);
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
      if (mounted) setState(() {});
    } catch (error) {
      widget.book.inkStrokes.insert(index, removed);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível desfazer o traço: $error')),
        );
      }
    }
  }

  int _currentInkPage(Size size) {
    if (widget.book.ext == 'cbz') return comicPageIndex;
    if (widget.book.ext == 'pdf') {
      try { return pdfController.pageNumber ?? 1; } catch (_) { return 1; }
    }
    return scroll.hasClients && size.height > 0 ? (scroll.offset / size.height).floor() : 0;
  }

  int _virtualPageAt(Offset position, Size area) {
    final documentY = (scroll.hasClients ? scroll.offset : 0.0) + position.dy;
    return area.height > 0 ? (documentY / area.height).floor() : 0;
  }

  double _virtualPageY(Offset position, Size area, int page) {
    final documentY = (scroll.hasClients ? scroll.offset : 0.0) + position.dy;
    return (documentY - page * area.height).clamp(0.0, area.height).toDouble();
  }

  bool _isStylus(PointerEvent event) =>
      event.kind == PointerDeviceKind.stylus || event.kind == PointerDeviceKind.invertedStylus;

  void _pointerDown(
    PointerDownEvent event,
    Size area, {
    int? pageNumber,
  }) {
    if (insertTextMode) return;
    if (stylusMode && _isStylus(event)) {
      inkPointerId = event.pointer;
      inkPage = pageNumber ?? (widget.book.ext == 'cbz'
          ? comicPageIndex
          : _virtualPageAt(event.localPosition, area));
      final y = pageNumber == null && widget.book.ext != 'cbz'
          ? _virtualPageY(event.localPosition, area, inkPage)
          : event.localPosition.dy;
      activeInkPoints = [
        Offset(
          (event.localPosition.dx / area.width).clamp(0.0, 1.0).toDouble(),
          (y / area.height).clamp(0.0, 1.0).toDouble(),
        ),
      ];
      setState(() {});
      return;
    }
    if (event.kind == PointerDeviceKind.touch) {
      fingerPointerId = event.pointer;
      fingerDownPosition = event.localPosition;
    }
  }

  void _pointerMove(PointerMoveEvent event, Size area) {
    if (stylusMode && _isStylus(event) &&
        event.pointer == inkPointerId && activeInkPoints != null) {
      final y = widget.book.ext == 'pdf' || widget.book.ext == 'cbz'
          ? event.localPosition.dy
          : _virtualPageY(event.localPosition, area, inkPage);
      activeInkPoints!.add(Offset(
        (event.localPosition.dx / area.width).clamp(0.0, 1.0).toDouble(),
        (y / area.height).clamp(0.0, 1.0).toDouble(),
      ));
      setState(() {});
      return;
    }
    if (event.pointer == fingerPointerId && fingerDownPosition != null &&
        (event.localPosition - fingerDownPosition!).distance > 12) {
      fingerPointerId = null;
      fingerDownPosition = null;
    }
  }

  void _pointerUp(
    PointerUpEvent event,
    Size area, {
    int? pageNumber,
  }) {
    if (insertTextMode &&
        (event.kind == PointerDeviceKind.touch || _isStylus(event))) {
      unawaited(_insertTextAt(
        event.localPosition,
        area,
        pageNumber: pageNumber,
      ));
      return;
    }

    if (stylusMode && _isStylus(event) &&
        event.pointer == inkPointerId && activeInkPoints != null) {
      final stroke = InkStroke(page: inkPage, points: List<Offset>.of(activeInkPoints!));
      widget.book.inkStrokes.add(stroke);
      activeInkPoints = null;
      inkPointerId = null;
      setState(() {});
      () async {
        try {
          if (widget.book.ext == 'pdf') {
            await _rebuildPdf();
          } else {
            await widget.onSave();
          }
        } catch (error) {
          widget.book.inkStrokes.remove(stroke);
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Não foi possível salvar a escrita: $error')),
            );
          }
        }
      }();
      return;
    }

    if (event.kind == PointerDeviceKind.touch &&
        event.pointer == fingerPointerId &&
        fingerDownPosition != null &&
        (event.localPosition - fingerDownPosition!).distance <= 12) {
      _turnPageByFinger(event.localPosition, area);
    }
    fingerPointerId = null;
    fingerDownPosition = null;
  }

  void _pointerCancel(PointerCancelEvent event) {
    if (event.pointer == inkPointerId) {
      activeInkPoints = null;
      inkPointerId = null;
      if (mounted) setState(() {});
    }
    if (event.pointer == fingerPointerId) {
      fingerPointerId = null;
      fingerDownPosition = null;
    }
  }
  void _turnPageByFinger(Offset tap,Size area){
    final step=tap.dx<area.width*.35?-1:1;
    if(widget.book.ext=='cbz'){if(comicPages.isEmpty||!comicController.hasClients)return;final next=(comicPageIndex+step).clamp(0,comicPages.length-1);comicController.animateToPage(next,duration:const Duration(milliseconds:220),curve:Curves.easeOut);return;}
    if(widget.book.ext=='pdf'){try{final next=((pdfController.pageNumber??1)+step).clamp(1,pdfController.pageCount);pdfController.goToPage(pageNumber:next);}catch(_){}return;}
    if(!scroll.hasClients)return;final next=(scroll.offset+area.height*step).clamp(0.0,scroll.position.maxScrollExtent).toDouble();scroll.animateTo(next,duration:const Duration(milliseconds:220),curve:Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final isPdf = widget.book.ext == 'pdf';
    return Scaffold(
      backgroundColor: sepia ? const Color(0xfff1e7d1) : null,
      appBar: AppBar(title: Text(widget.book.name, maxLines: 1, overflow: TextOverflow.ellipsis), actions: [
        if(widget.book.ext=='cbz') IconButton(tooltip:'OCR da página do quadrinho', onPressed:_ocrComicPage, icon:const Icon(Icons.document_scanner_outlined)),
        if(isPdf) IconButton(tooltip: 'Inserir imagem no PDF', onPressed: _insertImage, icon: const Icon(Icons.add_photo_alternate_outlined)),
        IconButton(tooltip: 'Marcações e textos salvos', onPressed: _showHighlights, icon: const Icon(Icons.edit_note)),
        IconButton(tooltip:'Buscar no livro',onPressed:_searchBook,icon:const Icon(Icons.search)),
        IconButton(tooltip: 'Diminuir texto', onPressed: () => setState(() => size = (size - 1).clamp(14, 34)), icon: const Icon(Icons.text_decrease)),
        IconButton(tooltip: 'Aumentar texto', onPressed: () => setState(() => size = (size + 1).clamp(14, 34)), icon: const Icon(Icons.text_increase)),
        IconButton(tooltip: 'Tema sépia', onPressed: () => setState(() => sepia = !sepia), icon: const Icon(Icons.palette_outlined)),
        PopupMenuButton<String>(itemBuilder: (_) => [PopupMenuItem(value:'stylus',child:Row(children:[Icon(stylusMode?Icons.check_box:Icons.check_box_outline_blank),const SizedBox(width:10),const Text('Escrever à mão livre') ])),if(stylusMode)const PopupMenuItem(value:'undo-ink',child:Text('Desfazer último traço')),if(isSpeaking)const PopupMenuItem(value:'stop',child:Text('Parar leitura')),const PopupMenuItem(value: 'tts', child: Text('Ler em voz alta')), const PopupMenuItem(value:'voice',child:Text('Velocidade da voz')),const PopupMenuItem(value:'sleep',child:Text('Temporizador de leitura')), const PopupMenuItem(value: 'note', child: Text('Anotação do livro'))], onSelected: (v) async {
          if(v=='stylus'){await _toggleStylusMode();return;}
          if(v=='undo-ink'){await _undoInkStroke();return;}
          if(v=='stop'){await _stopSpeaking();return;}
          if (v == 'tts') { await _speak(); return; }
          if (v == 'voice') { await _voiceSettings(); return; }
          if (v == 'sleep') { await _sleepSettings(); return; }
          if (v == 'note') { final c = TextEditingController(text: widget.book.note); await showDialog(context: context, builder: (d) => AlertDialog(title: const Text('Anotação do livro'), content: TextField(controller: c, maxLines: 5), actions: [FilledButton(onPressed: () async { widget.book.note = c.text; await widget.onSave(); if (d.mounted) Navigator.pop(d); }, child: const Text('Salvar'))])); c.dispose(); }
        }),
      ]),
      body: LayoutBuilder(builder:(context,constraints){
        final reader = isPdf
            ? PdfViewer.data(
                bytes,
                key: ValueKey<int>(pdfRevision),
                sourceName: widget.book.name,
                controller: pdfController,
                params: PdfViewerParams(
                  pagePaintCallbacks: [pdfTextSearcher.pageTextMatchPaintCallback],
                  pageOverlaysBuilder: (overlayContext, pageRect, page) {
                    if (!stylusMode && !insertTextMode) return const [];
                    final area = pageRect.size;
                    return [
                      Positioned.fill(
                        child: Stack(
                          children: [
                            IgnorePointer(
                              child: CustomPaint(
                                painter: _InkPainter(
                                  strokes: const [],
                                  page: page.pageNumber,
                                  active: activeInkPoints == null || inkPage != page.pageNumber
                                      ? null
                                      : InkStroke(page: inkPage, points: activeInkPoints!),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Listener(
                                behavior: HitTestBehavior.opaque,
                                onPointerDown: (event) => _pointerDown(event, area, pageNumber: page.pageNumber),
                                onPointerMove: (event) => _pointerMove(event, area),
                                onPointerUp: (event) => _pointerUp(event, area, pageNumber: page.pageNumber),
                                onPointerCancel: _pointerCancel,
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ];
                  },
                  textSelectionParams: PdfTextSelectionParams(
                    onTextSelectionChange: (selection) async {
                      if (!selection.hasSelectedText) {
                        if (mounted) {
                          setState(() {
                            selectedText = '';
                            selectedPdfBoxes = [];
                            selectedTextIsOcr = false;
                          });
                        }
                        return;
                      }
                      final quote = (await selection.getSelectedText()).trim();
                      final ranges = await selection.getSelectedTextRanges();
                      final boxes = <PdfHighlightBox>[];
                      for (final range in ranges) {
                        if (range.pageNumber < 1 || range.pageNumber > pdfController.pages.length) continue;
                        final page = pdfController.pages[range.pageNumber - 1];
                        for (final fragment in range.enumerateFragmentBoundingRects()) {
                          final rect = fragment.bounds;
                          if (rect.isEmpty) continue;
                          boxes.add(PdfHighlightBox(
                            page: range.pageNumber,
                            pageWidth: page.width,
                            pageHeight: page.height,
                            left: rect.left,
                            bottom: rect.bottom,
                            right: rect.right,
                            top: rect.top,
                          ));
                        }
                      }
                      if (mounted) {
                        setState(() {
                          selectedText = quote;
                          selectedPdfBoxes = boxes;
                          selectedTextIsOcr = false;
                        });
                      }
                    },
                  ),
                ),
              )
            : widget.book.ext == 'cbz'
                ? PageView.builder(
                    controller: comicController,
                    physics: stylusMode || insertTextMode ? const NeverScrollableScrollPhysics() : null,
                    itemCount: comicPages.length,
                    itemBuilder: (pageContext, index) => LayoutBuilder(
                      builder: (pageContext, pageConstraints) {
                        final area = Size(pageConstraints.maxWidth, pageConstraints.maxHeight);
                        final pageReader = InteractiveViewer(
                          child: Center(
                            child: Image.memory(
                              Uint8List.fromList(comicPages[index].content as List<int>),
                              fit: BoxFit.contain,
                            ),
                          ),
                        );
                        final pageNotes = widget.book.textAnnotations.where((annotation) => annotation.page == index);
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            if (stylusMode || insertTextMode) IgnorePointer(child: pageReader) else pageReader,
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _InkPainter(
                                    strokes: widget.book.inkStrokes,
                                    page: index,
                                    active: activeInkPoints == null || inkPage != index
                                        ? null
                                        : InkStroke(page: inkPage, points: activeInkPoints!),
                                  ),
                                ),
                              ),
                            ),
                            ...pageNotes.map((annotation) => _positionTextAnnotation(annotation, area)),
                            if (stylusMode || insertTextMode)
                              Positioned.fill(
                                child: Listener(
                                  behavior: HitTestBehavior.opaque,
                                  onPointerDown: (event) => _pointerDown(event, area, pageNumber: index),
                                  onPointerMove: (event) => _pointerMove(event, area),
                                  onPointerUp: (event) => _pointerUp(event, area, pageNumber: index),
                                  onPointerCancel: _pointerCancel,
                                  child: const SizedBox.expand(),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    onPageChanged: (index) {
                      setState(() {
                        comicPageIndex = index;
                        recognizedComicText = '';
                        selectedText = '';
                        selectedTextIsOcr = false;
                      });
                      if (comicPages.isNotEmpty) {
                        widget.book.progress = (index + 1) / comicPages.length;
                        widget.onSave();
                      }
                    },
                  )
                : NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.maxScrollExtent > 0) {
                        widget.book.progress = (notification.metrics.pixels / notification.metrics.maxScrollExtent).clamp(0.0, 1.0);
                        if (notification is ScrollEndNotification) widget.onSave();
                      }
                      return false;
                    },
                    child: ListView(
                      controller: scroll,
                      physics: stylusMode || insertTextMode ? const NeverScrollableScrollPhysics() : null,
                      padding: const EdgeInsets.fromLTRB(26, 28, 26, 100),
                      children: [
                        Text(
                          widget.book.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
                          style: TextStyle(fontSize: size + 8, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 26),
                        SelectableText.rich(
                          TextSpan(style: TextStyle(fontSize: size, height: 1.75), children: _textSpans()),
                          onSelectionChanged: (selection, cause) {
                            if (selection.isValid && !selection.isCollapsed && selection.start >= 0 && selection.end <= text.length) {
                              setState(() {
                                selectionStart = selection.start;
                                selectionEnd = selection.end;
                                selectedText = text.substring(selection.start, selection.end).trim();
                                selectedTextIsOcr = false;
                              });
                            }
                          },
                        ),
                      ],
                    ),
                  );

        if (isPdf || widget.book.ext == 'cbz') return reader;

        final area = constraints.biggest;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (stylusMode || insertTextMode) IgnorePointer(child: reader) else reader,
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: scroll,
                  builder: (context, _) {
                    final offset = scroll.hasClients ? scroll.offset : 0.0;
                    final firstPage = area.height > 0 ? (offset / area.height).floor() : 0;
                    final pageOffset = area.height > 0 ? offset - firstPage * area.height : 0.0;
                    final visibleNotes = widget.book.textAnnotations.where(
                      (annotation) => annotation.page >= firstPage - 1 && annotation.page <= firstPage + 2,
                    );
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _VirtualPageInkPainter(
                              strokes: widget.book.inkStrokes,
                              active: activeInkPoints == null ? null : InkStroke(page: inkPage, points: activeInkPoints!),
                              firstPage: firstPage,
                              pageHeight: area.height,
                              pageOffset: pageOffset,
                            ),
                          ),
                        ),
                        ...visibleNotes.map((annotation) => _positionTextAnnotation(
                          annotation,
                          area,
                          topOffset: (annotation.page - firstPage) * area.height - pageOffset,
                        )),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (stylusMode || insertTextMode)
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) => _pointerDown(event, area),
                  onPointerMove: (event) => _pointerMove(event, area),
                  onPointerUp: (event) => _pointerUp(event, area),
                  onPointerCancel: _pointerCancel,
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        );
      }),
      bottomNavigationBar: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (activeSearchQuery.isNotEmpty) _searchStatusBar(isPdf),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (selectedText.isNotEmpty && !selectedTextIsOcr) TextButton.icon(onPressed: _addHighlight, icon: const Icon(Icons.edit_note), label: const Text('Grifar')),
              if (selectedText.isNotEmpty) IconButton(tooltip: 'Traduzir trecho', onPressed: _translateSelection, icon: const Icon(Icons.translate)),
              if (selectedText.isNotEmpty) IconButton(tooltip: 'Pesquisar termo no dicionário inglês', onPressed: _lookupTerm, icon: const Icon(Icons.menu_book_outlined)),
              if (selectedText.isNotEmpty) IconButton(tooltip: 'Criar flashcard com o trecho', onPressed: _addFlashcard, icon: const Icon(Icons.style_outlined)),
              TextButton.icon(
                onPressed: _toggleStylusMode,
                icon: Icon(stylusMode ? Icons.edit_off : Icons.draw_outlined),
                label: Text(stylusMode ? 'Concluir escrita' : 'Escrever'),
              ),
              TextButton.icon(
                onPressed: _toggleTextInsertionMode,
                icon: Icon(insertTextMode ? Icons.close : Icons.text_fields),
                label: Text(insertTextMode ? 'Cancelar texto' : 'Inserir texto'),
              ),
              IconButton(
                tooltip: 'Parar leitura',
                onPressed: isSpeaking ? _stopSpeaking : null,
                icon: const Icon(Icons.stop_circle_outlined),
              ),
              IconButton(tooltip: 'Ler seleção ou página', onPressed: _speak, icon: const Icon(Icons.volume_up_outlined)),
              const SizedBox(width: 8),
              Text('${(widget.book.progress * 100).round()}%'),
            ]),
          ),
        ),
      ])),
    );
  }

  List<InlineSpan> _textSpans() {
    final marks = [...widget.book.highlights]..sort((a, b) => a.start.compareTo(b.start));
    final boundaries = <int>{0, text.length};
    for (final mark in marks) {
      boundaries.add(mark.start.clamp(0, text.length));
      boundaries.add(mark.end.clamp(0, text.length));
    }
    for (final match in textSearchMatches) {
      boundaries.add(match.clamp(0, text.length));
      boundaries.add((match + activeSearchQuery.length).clamp(0, text.length));
    }

    final positions = boundaries.toList()..sort();
    final spans = <InlineSpan>[];
    for (var i = 0; i < positions.length - 1; i++) {
      final start = positions[i];
      final end = positions[i + 1];
      if (end <= start) continue;

      BookHighlight? savedMark;
      for (final mark in marks) {
        if (mark.start <= start && mark.end >= end && mark.end > mark.start) {
          savedMark = mark;
        }
      }
      final matchIndex = textSearchMatches.indexWhere(
        (match) => match <= start && match + activeSearchQuery.length >= end,
      );
      final isCurrentMatch = matchIndex >= 0 && matchIndex == textSearchIndex;
      final searchColor = isCurrentMatch ? const Color(0xffffab91) : const Color(0xffffe082);
      spans.add(TextSpan(
        text: text.substring(start, end),
        style: TextStyle(
          backgroundColor: isCurrentMatch
              ? searchColor
              : matchIndex >= 0
                  ? searchColor
                  : savedMark == null
                      ? null
                      : Color(savedMark.color),
          decoration: savedMark == null ? null : TextDecoration.underline,
          decorationColor: savedMark == null ? null : Color(savedMark.color),
          decorationThickness: savedMark == null ? null : 3,
        ),
      ));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: text));
    return spans;
  }

  Future<void> _insertTextAt(
    Offset position,
    Size area, {
    int? pageNumber,
  }) async {
    final controller = TextEditingController();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Inserir texto na página'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 2,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Digite o texto que deseja inserir',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Inserir'),
          ),
        ],
      ),
    );
    final value = controller.text.trim();
    controller.dispose();
    if (accepted != true || value.isEmpty || !mounted) return;

    late final BookTextAnnotation annotation;
    if (widget.book.ext == 'pdf') {
      final number = (pageNumber ?? pdfController.pageNumber ?? 1)
          .clamp(1, pdfController.pages.length).toInt();
      final page = pdfController.pages[number - 1];
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: page.width,
        pageHeight: page.height,
        x: (position.dx / area.width * page.width).clamp(0.0, page.width).toDouble(),
        y: (position.dy / area.height * page.height).clamp(0.0, page.height).toDouble(),
        width: (page.width * .58).clamp(80.0, page.width).toDouble(),
        fontSize: 16,
        text: value,
      );
    } else {
      final isComic = widget.book.ext == 'cbz';
      final number = isComic ? (pageNumber ?? comicPageIndex) : _virtualPageAt(position, area);
      final y = isComic ? position.dy : _virtualPageY(position, area, number);
      annotation = BookTextAnnotation(
        page: number,
        pageWidth: area.width,
        pageHeight: area.height,
        x: position.dx.clamp(0.0, area.width).toDouble(),
        y: y.clamp(0.0, area.height).toDouble(),
        width: area.width * .58,
        fontSize: 18,
        text: value,
      );
    }

    widget.book.textAnnotations.add(annotation);
    try {
      if (widget.book.ext == 'pdf') {
        await _rebuildPdf();
      } else {
        await widget.onSave();
      }
      if (mounted) setState(() {});
    } catch (error) {
      widget.book.textAnnotations.remove(annotation);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível inserir o texto: $error')),
        );
      }
    }
  }

  Widget _positionTextAnnotation(
    BookTextAnnotation annotation,
    Size area, {
    double topOffset = 0,
  }) {
    final scaleX = area.width / annotation.pageWidth;
    final scaleY = area.height / annotation.pageHeight;
    return Positioned(
      left: annotation.x * scaleX,
      top: annotation.y * scaleY + topOffset,
      width: (annotation.width * scaleX).clamp(40.0, area.width).toDouble(),
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x22ffeb3b),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Text(
              annotation.text,
              style: TextStyle(
                color: Color(annotation.color),
                fontSize: (annotation.fontSize * scaleY).clamp(10.0, 32.0).toDouble(),
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _addHighlight() async {
    final start = selectionStart, end = selectionEnd; final quote = selectedText;
    if (quote.isEmpty || ((start == null || end == null) && widget.book.ext != 'pdf') || (widget.book.ext == 'pdf' && selectedPdfBoxes.isEmpty)) return;
    const colors = [0xffffeb3b, 0xff80cbc4, 0xffffab91, 0xffce93d8];
    final color = await showModalBottomSheet<int>(context: context, builder: (c) => SafeArea(child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Escolha a cor do marca-texto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)), const SizedBox(height: 16), Wrap(spacing: 14, children: colors.map((v) => InkWell(onTap: () => Navigator.pop(c, v), child: CircleAvatar(backgroundColor: Color(v), child: const Icon(Icons.edit_note, color: Colors.black87)))).toList())]))));
    if (color == null || !mounted) return;
    final note = TextEditingController();
    final accepted = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Salvar marca-texto'), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: double.infinity, padding: const EdgeInsets.all(10), color: Color(color), child: Text(quote, maxLines: 5, overflow: TextOverflow.ellipsis)), const SizedBox(height: 12), TextField(controller: note, decoration: const InputDecoration(labelText: 'Nota opcional'))]), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Grifar'))]));
    if (accepted != true) return;
    widget.book.highlights.add(BookHighlight(start: start ?? 0, end: end ?? 0, quote: quote, color: color, note: note.text, pdfBoxes: widget.book.ext == 'pdf' ? List<PdfHighlightBox>.of(selectedPdfBoxes) : []));
    if (widget.book.ext == 'pdf') {
      try { await _rebuildPdf(); } catch (e) { widget.book.highlights.removeLast(); if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível gravar a marcação no PDF: $e'))); return; }
    } else {
      await widget.onSave();
    }
    if (mounted) setState(() { selectedText = ''; selectedPdfBoxes = []; });
  }

  Future<Uint8List> _inkPng(
    List<InkStroke> strokes,
    double pageWidth,
    double pageHeight,
  ) async {
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width * (pageWidth / 400) * scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          Offset(
            stroke.points.first.dx * pageWidth * scale,
            stroke.points.first.dy * pageHeight * scale,
          ),
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path()
          ..moveTo(
            stroke.points.first.dx * pageWidth * scale,
            stroke.points.first.dy * pageHeight * scale,
          );
        for (final point in stroke.points.skip(1)) {
          path.lineTo(point.dx * pageWidth * scale, point.dy * pageHeight * scale);
        }
        canvas.drawPath(path, paint);
      }
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const FormatException('Falha ao renderizar a escrita.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _textAnnotationsPng(
    List<BookTextAnnotation> annotations,
    double pageWidth,
    double pageHeight,
  ) async {
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final annotation in annotations) {
      final painter = TextPainter(
        text: TextSpan(
          text: annotation.text,
          style: TextStyle(
            color: Color(annotation.color),
            fontSize: annotation.fontSize * scale,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: annotation.width * scale);
      painter.paint(canvas, Offset(annotation.x * scale, annotation.y * scale));
    }
    final image = await recorder.endRecording().toImage(
      (pageWidth * scale).ceil(),
      (pageHeight * scale).ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const FormatException('Falha ao renderizar o texto inserido.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<Uint8List> _highlightPng(List<PdfHighlightBox> boxes, int color, double pageWidth, double pageHeight) async {
    const scale = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final paint = ui.Paint()..color = Color(color).withValues(alpha: .34);
    for (final box in boxes) {
      final left = box.left * scale;
      final top = (pageHeight - box.top) * scale;
      final width = (box.right - box.left) * scale;
      final height = (box.top - box.bottom) * scale;
      if (width > 0 && height > 0) canvas.drawRect(Rect.fromLTWH(left, top, width, height), paint);
    }
    final image = await recorder.endRecording().toImage((pageWidth * scale).ceil(), (pageHeight * scale).ceil());
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw const FormatException('Falha ao renderizar o destaque.');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _rebuildPdf() {
    _pdfRebuildRequested = true;
    return _pdfRebuildInFlight ??= _drainPdfRebuildQueue();
  }

  Future<void> _drainPdfRebuildQueue() async {
    try {
      while (_pdfRebuildRequested) {
        _pdfRebuildRequested = false;
        await _rebuildPdfOnce();
        if (_pdfRebuildRequested) {
          await WidgetsBinding.instance.endOfFrame;
        }
      }
    } finally {
      _pdfRebuildInFlight = null;
      if (_pdfRebuildRequested) unawaited(_rebuildPdf());
    }
  }

  Future<void> _rebuildPdfOnce() async {
    final source = base64Decode(widget.book.pdfOriginalData ?? widget.book.data);
    final pdf = pdfm.Pdf();
    final output = pdfm.MemorySink();
    final groups = <String, List<PdfHighlightBox>>{};
    final colors = <String, int>{};
    for (final mark in widget.book.highlights) {
      for (final box in mark.pdfBoxes) {
        final key = '${box.page}:${mark.color}';
        groups.putIfAbsent(key, () => []).add(box);
        colors[key] = mark.color;
      }
    }
    try {
      await pdf.rewrite(pdfm.PdfInput(pdfm.MemorySource(source)), output, (editor) async {
        for (final entry in groups.entries) {
          final boxes = entry.value;
          if (boxes.isEmpty) continue;
          final first = boxes.first;
          final png = await _highlightPng(boxes, colors[entry.key]!, first.pageWidth, first.pageHeight);
          await editor.addImageStamp(pdfm.MemorySource(png), bounds: pdfm.PdfRect(x: 0, y: 0, width: first.pageWidth, height: first.pageHeight), pages: pdfm.PdfPages.single(first.page - 1));
        }
        final inkByPage = <int, List<InkStroke>>{};
        for (final stroke in widget.book.inkStrokes) {
          if (stroke.page >= 1 && stroke.page <= pdfController.pages.length) {
            inkByPage.putIfAbsent(stroke.page, () => []).add(stroke);
          }
        }
        for (final entry in inkByPage.entries) {
          final page = pdfController.pages[entry.key - 1];
          final png = await _inkPng(entry.value, page.width, page.height);
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(x: 0, y: 0, width: page.width, height: page.height),
            pages: pdfm.PdfPages.single(entry.key - 1),
          );
        }
        final textByPage = <int, List<BookTextAnnotation>>{};
        for (final annotation in widget.book.textAnnotations) {
          if (annotation.page >= 1 && annotation.page <= pdfController.pages.length) {
            textByPage.putIfAbsent(annotation.page, () => []).add(annotation);
          }
        }
        for (final entry in textByPage.entries) {
          final page = pdfController.pages[entry.key - 1];
          final png = await _textAnnotationsPng(entry.value, page.width, page.height);
          await editor.addImageStamp(
            pdfm.MemorySource(png),
            bounds: pdfm.PdfRect(x: 0, y: 0, width: page.width, height: page.height),
            pages: pdfm.PdfPages.single(entry.key - 1),
          );
        }
        for (final image in widget.book.images) {
          await editor.addImageStamp(pdfm.MemorySource(base64Decode(image.data)), bounds: pdfm.PdfRect(x: image.x, y: image.y, width: image.width, height: image.height), pages: pdfm.PdfPages.single(image.page - 1));
        }
      });
      widget.book.data = base64Encode(output.takeBytes());
      await widget.onSave();
      final currentPage = pdfController.pageNumber ?? 1;
      final nextController = PdfViewerController();
      void restorePage() {
        if (!nextController.isReady) return;
        nextController.removeListener(restorePage);
        if (mounted) nextController.goToPage(pageNumber: currentPage.clamp(1, nextController.pageCount));
      }
      nextController.addListener(restorePage);
      pdfTextSearcher.removeListener(_onPdfSearchChanged);
      pdfTextSearcher.dispose();
      final nextSearcher = PdfTextSearcher(nextController)..addListener(_onPdfSearchChanged);
      setState(() {
        bytes = base64Decode(widget.book.data);
        pdfRevision++;
        pdfController = nextController;
        pdfTextSearcher = nextSearcher;
        activeSearchQuery = '';
      });

    } finally {
      await pdf.dispose();
    }
  }

  Future<void> _insertImage() async {
    final picked = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['png', 'jpg', 'jpeg']);
    if (picked.isEmpty) return;
    final file = picked.first;
    final imageBytes = await file.readAsBytes();
    final pageNumber = pdfController.pageNumber ?? 1;
    if (pageNumber < 1 || pageNumber > pdfController.pages.length) return;
    final page = pdfController.pages[pageNumber - 1];
    final codec = await ui.instantiateImageCodec(imageBytes);
    final frame = await codec.getNextFrame();
    final ratio = frame.image.width / frame.image.height;
    frame.image.dispose();
    codec.dispose();
    if (!mounted) return;
    final widthController = TextEditingController(text: (page.width * .35).toStringAsFixed(0));
    final confirmed = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: Text('Inserir imagem · página $pageNumber'), content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('A imagem será centralizada na página. Informe a largura em pontos; a proporção original será mantida.'),
      const SizedBox(height: 12),
      TextField(controller: widthController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Largura (pt)')),
    ]), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Inserir'))]));
    if (confirmed != true || !mounted) return;
    final width = double.tryParse(widthController.text.replaceAll(',', '.'));
    if (width == null || width <= 0 || width > page.width) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe uma largura válida, menor ou igual à largura da página.')));
      return;
    }
    final height = width / ratio;
    if (height > page.height) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('A imagem é maior que a página. Reduza a largura.')));
      return;
    }
    widget.book.images.add(BookImage(name: file.name, page: pageNumber, x: (page.width - width) / 2, y: (page.height - height) / 2, width: width, height: height, data: base64Encode(imageBytes)));
    try {
      await _rebuildPdf();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Imagem inserida e salva no PDF.')));
    } catch (e) {
      widget.book.images.removeLast();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível inserir a imagem: $e')));
    }
  }

  Future<void> _addFlashcard() async {
    if (selectedText.isEmpty) return;
    final question = TextEditingController(); final answer = TextEditingController(text: selectedText);
    final accepted = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('Novo flashcard'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: question, decoration: const InputDecoration(labelText: 'Pergunta')), const SizedBox(height: 10), TextField(controller: answer, maxLines: 3, decoration: const InputDecoration(labelText: 'Resposta'))]), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Salvar'))]));
    if (accepted != true || question.text.trim().isEmpty || answer.text.trim().isEmpty) return;
    widget.book.flashcards.add(BookFlashcard(front: question.text.trim(), back: answer.text.trim())); await widget.onSave();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Flashcard adicionado ao livro.')));
  }

  String _translationLanguageName(TranslateLanguage language) {
    const names = <String, String>{
      'arabic': 'Árabe',
      'chinese': 'Chinês',
      'dutch': 'Holandês',
      'english': 'Inglês',
      'french': 'Francês',
      'german': 'Alemão',
      'greek': 'Grego',
      'hindi': 'Hindi',
      'indonesian': 'Indonésio',
      'italian': 'Italiano',
      'japanese': 'Japonês',
      'korean': 'Coreano',
      'polish': 'Polonês',
      'portuguese': 'Português',
      'russian': 'Russo',
      'spanish': 'Espanhol',
      'swedish': 'Sueco',
      'thai': 'Tailandês',
      'turkish': 'Turco',
      'ukrainian': 'Ucraniano',
      'vietnamese': 'Vietnamita',
    };
    final label = language.name;
    return names[label] ?? '${label[0].toUpperCase()}${label.substring(1)}';
  }

  Future<void> _translateSelection() async {
    final original = selectedText.trim();
    if (original.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecione um trecho para traduzir.')));
      return;
    }

    var sourceLanguage = TranslateLanguage.english;
    var targetLanguage = TranslateLanguage.portuguese;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Traduzir trecho'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<TranslateLanguage>(
              initialValue: sourceLanguage,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Idioma original'),
              items: TranslateLanguage.values.map((language) => DropdownMenuItem(
                value: language,
                child: Text(_translationLanguageName(language)),
              )).toList(),
              onChanged: (value) {
                if (value != null) setDialogState(() => sourceLanguage = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<TranslateLanguage>(
              initialValue: targetLanguage,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Traduzir para'),
              items: TranslateLanguage.values.map((language) => DropdownMenuItem(
                value: language,
                child: Text(_translationLanguageName(language)),
              )).toList(),
              onChanged: (value) {
                if (value != null) setDialogState(() => targetLanguage = value);
              },
            ),
            const SizedBox(height: 12),
            const Text('Os modelos necessários são baixados automaticamente na primeira utilização. Depois, a tradução funciona no próprio dispositivo.'),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Traduzir')),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    if (sourceLanguage == targetLanguage) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Escolha idiomas diferentes.')));
      return;
    }

    OnDeviceTranslator? translator;
    try {
      translator = OnDeviceTranslator(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preparando a tradução no dispositivo…')));
      final translated = await translator.translateText(original);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Tradução · ${_translationLanguageName(sourceLanguage)} → ${_translationLanguageName(targetLanguage)}'),
          content: SizedBox(width: 480, child: SingleChildScrollView(child: SelectableText(translated))),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: translated)),
              child: const Text('Copiar'),
            ),
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Fechar')),
          ],
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível traduzir o trecho: $e')));
    } finally {
      await translator?.close();
    }
  }

  Future<void> _lookupTerm() async {
    final selectedWord = RegExp(r"[A-Za-z][A-Za-z'-]*").firstMatch(selectedText)?.group(0) ?? selectedText.trim();
    final controller = TextEditingController(text: selectedWord);
    final term = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pesquisar termo'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(labelText: 'Termo em inglês', hintText: 'Ex.: procurement'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Pesquisar')),
        ],
      ),
    );
    final query = term?.trim() ?? '';
    if (query.isEmpty) return;
    if (query.length > 80) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pesquise uma palavra ou expressão curta.')));
      return;
    }

    if (!RegExp(r"^[A-Za-z][A-Za-z' -]*$").hasMatch(query)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Informe um termo em inglês usando letras, espaços ou hífen.')));
      return;
    }

    final client = HttpClient();
    try {
      final uri = Uri.https('api.dictionaryapi.dev', '/api/v2/entries/en/$query');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      final response = await request.close().timeout(const Duration(seconds: 12));
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 12));
      if (response.statusCode == 404) {
        if (mounted) { await showDialog<void>(context: context, builder: (d) => AlertDialog(
          title: Text(query),
          content: const Text('Nenhuma definição foi encontrada no dicionário inglês. Verifique a grafia ou tente pesquisar uma palavra isolada.'),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Fechar'))],
        )); }
        return;
      }
      if (response.statusCode != 200) throw HttpException('O dicionário respondeu ${response.statusCode}.');
      final decoded = jsonDecode(body);
      final entries = decoded is List ? decoded : const [];
      final definitions = <String>[];
      for (final entry in entries) {
        final phonetic = entry['phonetic']?.toString();
        if (phonetic != null && phonetic.isNotEmpty) definitions.add('Pronúncia: $phonetic');
        final meanings = entry['meanings'] as List? ?? const [];
        for (final meaning in meanings) {
          final partOfSpeech = meaning['partOfSpeech']?.toString() ?? '';
          if (partOfSpeech.isNotEmpty) definitions.add(partOfSpeech);
          final items = meaning['definitions'] as List? ?? const [];
          for (final item in items.take(4)) {
            final definition = item['definition']?.toString() ?? '';
            if (definition.isEmpty) continue;
            definitions.add('• $definition');
            final example = item['example']?.toString();
            if (example != null && example.isNotEmpty) definitions.add('Exemplo: $example');
          }
        }
      }
      final result = definitions.isEmpty ? 'Nenhuma definição disponível para este termo.' : definitions.join('\n\n');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          title: Text('Dicionário inglês · $query'),
          content: SizedBox(width: 480, child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SelectableText(result), const SizedBox(height: 10), const Text('Fonte: Free Dictionary API', style: TextStyle(fontSize: 12, color: Colors.grey))]))),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Fechar'))],
        ),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível consultar o dicionário. Verifique a conexão com a internet. ($e)')));
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _ocrComicPage() async {
    if(comicPages.isEmpty)return;
    final script=await showModalBottomSheet<TextRecognitionScript>(context:context,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[const ListTile(title:Text('Idioma do texto da página')), ...<TextRecognitionScript, String>{TextRecognitionScript.latin:'Latino',TextRecognitionScript.chinese:'Chinês',TextRecognitionScript.japanese:'Japonês',TextRecognitionScript.korean:'Coreano',TextRecognitionScript.devanagiri:'Devanágari'}.entries.map((e)=>ListTile(title:Text(e.value),onTap:()=>Navigator.pop(c,e.key)))])));
    if(script==null)return;
    final entry=comicPages[comicPageIndex]; final ext=RegExp(r'\.(png|jpe?g|webp)$',caseSensitive:false).firstMatch(entry.name)?.group(1)??'png'; final file=File('${Directory.systemTemp.path}${Platform.pathSeparator}readcon-ocr-${DateTime.now().microsecondsSinceEpoch}.$ext');
    TextRecognizer? recognizer;
    try {
      await file.writeAsBytes(entry.content as List<int>,flush:true);
      recognizer=TextRecognizer(script:script);
      final result=await recognizer.processImage(InputImage.fromFilePath(file.path));
      if(!mounted)return;
      setState(() {
        recognizedComicText = result.text.trim();
        selectedText = recognizedComicText;
        selectedTextIsOcr = recognizedComicText.isNotEmpty;
      });
      await showDialog<void>(context:context,builder:(d)=>AlertDialog(title:const Text('Texto reconhecido'),content:SizedBox(width:420,child:SingleChildScrollView(child:SelectableText(result.text.isEmpty?'Nenhum texto reconhecido nesta página.':result.text))),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Fechar'))]));
    } catch(e) { if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Não consegui reconhecer esta página: $e'))); }
    finally { await recognizer?.close(); if(await file.exists())await file.delete(); }
  }

  void _showHighlights() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .72,
        child: ListView(
          children: [
            const ListTile(
              title: Text('Marcações e textos salvos', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            if (widget.book.highlights.isEmpty &&
                widget.book.textAnnotations.isEmpty &&
                widget.book.inkStrokes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Ainda não há marcações nem escrita salva.'),
              ),
            ...widget.book.highlights.asMap().entries.map((entry) => ListTile(
              leading: CircleAvatar(backgroundColor: Color(entry.value.color)),
              title: Text(entry.value.quote, maxLines: 3, overflow: TextOverflow.ellipsis),
              subtitle: entry.value.note.isEmpty ? null : Text(entry.value.note),
              trailing: IconButton(
                tooltip: 'Excluir marcação salva',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final removed = widget.book.highlights.removeAt(entry.key);
                  if (mounted) setState(() {});
                  try {
                    if (widget.book.ext == 'pdf') {
                      await _rebuildPdf();
                    } else {
                      await widget.onSave();
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  } catch (error) {
                    widget.book.highlights.insert(entry.key, removed);
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Não foi possível excluir a marcação: $error')),
                      );
                    }
                  }
                },
              ),
            )),
            ...widget.book.inkStrokes.asMap().entries.map((entry) => ListTile(
              leading: const Icon(Icons.draw_outlined),
              title: const Text('Escrita à mão livre'),
              subtitle: Text('Página ${entry.value.page + (widget.book.ext == "pdf" ? 0 : 1)}'),
              trailing: IconButton(
                tooltip: 'Excluir escrita salva',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final removed = widget.book.inkStrokes.removeAt(entry.key);
                  if (mounted) setState(() {});
                  try {
                    if (widget.book.ext == 'pdf') {
                      await _rebuildPdf();
                    } else {
                      await widget.onSave();
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  } catch (error) {
                    widget.book.inkStrokes.insert(entry.key, removed);
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Não foi possível excluir a escrita: $error')),
                      );
                    }
                  }
                },
              ),
            )),
            ...widget.book.textAnnotations.asMap().entries.map((entry) => ListTile(
              leading: const Icon(Icons.text_fields),
              title: Text(entry.value.text, maxLines: 3, overflow: TextOverflow.ellipsis),
              subtitle: Text('Texto inserido · página ${entry.value.page + (widget.book.ext == "pdf" ? 0 : 1)}'),
              trailing: IconButton(
                tooltip: 'Excluir texto salvo',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final removed = widget.book.textAnnotations.removeAt(entry.key);
                  if (mounted) setState(() {});
                  try {
                    if (widget.book.ext == 'pdf') {
                      await _rebuildPdf();
                    } else {
                      await widget.onSave();
                    }
                    if (sheetContext.mounted) Navigator.pop(sheetContext);
                  } catch (error) {
                    widget.book.textAnnotations.insert(entry.key, removed);
                    if (mounted) {
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Não foi possível excluir o texto: $error')),
                      );
                    }
                  }
                },
              ),
            )),
          ],
        ),
      ),
    ),
  );

  List<String> _speechChunks(String value) {
    const limit = 2600;
    final chunks = <String>[];
    var remaining = value.trim();
    while (remaining.isNotEmpty) {
      if (remaining.length <= limit) {
        chunks.add(remaining);
        break;
      }
      var end = remaining.lastIndexOf(RegExp(r'[.!?;:\n]'), limit);
      if (end < (limit * .55).round()) end = remaining.lastIndexOf(' ', limit);
      if (end <= 0) end = limit;
      chunks.add(remaining.substring(0, end + 1).trim());
      remaining = remaining.substring(end + 1).trimLeft();
    }
    return chunks;
  }

  Future<void> _stopSpeaking() async {
    stopReadingRequested = true;
    sleepTimer?.cancel();
    sleepTimer = null;
    await tts.stop();
    if (mounted) setState(() => isSpeaking = false);
  }

  Future<void> _speak() async {
    if (isSpeaking) {
      await _stopSpeaking();
      return;
    }
    var content = selectedText.trim();
    try {
      if (content.isEmpty && widget.book.ext == 'pdf') {
        final pageNumber = (pdfController.pageNumber ?? 1).clamp(1, pdfController.pageCount);
        content = (await pdfController.pages[pageNumber - 1].loadStructuredText()).fullText.trim();
      } else if (content.isEmpty && widget.book.ext == 'cbz') {
        content = recognizedComicText.trim();
      } else if (content.isEmpty) {
        content = text.trim();
      }
      if (content.isEmpty) {
        final message = widget.book.ext == 'cbz'
            ? 'Execute o OCR da página para disponibilizar o texto para leitura em voz alta.'
            : 'Não foi encontrado texto legível nesta página ou documento.';
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        return;
      }

      stopReadingRequested = false;
      if (mounted) setState(() => isSpeaking = true);
      await tts.setSpeechRate(speechRate);
      await tts.awaitSpeakCompletion(true);
      for (final chunk in _speechChunks(content)) {
        if (stopReadingRequested) break;
        await tts.speak(chunk);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Não foi possível iniciar a leitura em voz alta: $e')));
    } finally {
      if (mounted) setState(() => isSpeaking = false);
    }
  }
  Future<void> _voiceSettings() async { double value=speechRate; await showDialog<void>(context:context,builder:(d)=>StatefulBuilder(builder:(d,setDialog)=>AlertDialog(title:const Text('Velocidade da leitura em voz alta'),content:Column(mainAxisSize:MainAxisSize.min,children:[Slider(value:value,min:.25,max:.75,divisions:10,label:'${(value*100).round()}%',onChanged:(v)=>setDialog(()=>value=v)),Text('${(value*100).round()}% da velocidade normal')]),actions:[TextButton(onPressed:()=>Navigator.pop(d),child:const Text('Cancelar')),FilledButton(onPressed:(){setState(()=>speechRate=value);Navigator.pop(d);},child:const Text('Salvar'))]))); }
  Future<void> _sleepSettings() async { final mins=await showModalBottomSheet<int?>(context:context,builder:(c)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[const ListTile(title:Text('Parar a voz após')),for(final m in [15,30,60])ListTile(title:Text('$m minutos'),onTap:()=>Navigator.pop(c,m)),ListTile(title:const Text('Desativar temporizador'),onTap:()=>Navigator.pop(c,0))]))); if(mins==null)return; sleepTimer?.cancel(); if(mins==0){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Temporizador desativado.')));return;} sleepTimer=Timer(Duration(minutes:mins),(){_stopSpeaking();}); if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('A voz vai parar em $mins minutos.'))); }
  void _goToTextMatch(int index) {
    if (textSearchMatches.isEmpty || text.isEmpty) return;
    final next = ((index % textSearchMatches.length) + textSearchMatches.length) % textSearchMatches.length;
    setState(() => textSearchIndex = next);
    if (scroll.hasClients) {
      final target = scroll.position.maxScrollExtent * (textSearchMatches[next] / text.length);
      scroll.animateTo(target.clamp(0.0, scroll.position.maxScrollExtent), duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  void _clearBookSearch() {
    if (widget.book.ext == 'pdf') pdfTextSearcher.resetTextSearch();
    setState(() {
      activeSearchQuery = '';
      textSearchMatches = [];
      textSearchIndex = -1;
    });
  }

  Widget _searchStatusBar(bool isPdf) {
    final count = isPdf ? (pdfTextSearcher.totalMatchCount ?? pdfTextSearcher.matches.length) : textSearchMatches.length;
    final current = isPdf ? (pdfTextSearcher.currentIndex ?? -1) + 1 : textSearchIndex + 1;
    final message = isPdf && pdfTextSearcher.isSearching
        ? 'Pesquisando PDF · $count encontrados'
        : count == 0
            ? 'Nenhuma ocorrência encontrada'
            : '$current de $count ocorrências';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(children: [
        const Icon(Icons.search, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: Theme.of(context).textTheme.bodySmall)),
        IconButton(
          tooltip: 'Ocorrência anterior',
          visualDensity: VisualDensity.compact,
          onPressed: count == 0 ? null : () async {
            if (isPdf) {
              await pdfTextSearcher.goToPrevMatch();
            } else {
              _goToTextMatch(textSearchIndex - 1);
            }
          },
          icon: const Icon(Icons.keyboard_arrow_up),
        ),
        IconButton(
          tooltip: 'Próxima ocorrência',
          visualDensity: VisualDensity.compact,
          onPressed: count == 0 ? null : () async {
            if (isPdf) {
              await pdfTextSearcher.goToNextMatch();
            } else {
              _goToTextMatch(textSearchIndex + 1);
            }
          },
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
        IconButton(
          tooltip: 'Fechar pesquisa',
          visualDensity: VisualDensity.compact,
          onPressed: _clearBookSearch,
          icon: const Icon(Icons.close),
        ),
      ]),
    );
  }

  Future<void> _searchBook() async {
    final controller = TextEditingController(text: activeSearchQuery);
    final query = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buscar no livro'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Palavra ou frase'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Buscar')),
        ],
      ),
    );
    final value = query?.trim() ?? '';
    if (value.isEmpty || !mounted) return;

    if (widget.book.ext == 'pdf') {
      if (!pdfController.isReady) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('O PDF ainda está sendo carregado.')));
        return;
      }
      setState(() {
        activeSearchQuery = value;
        textSearchMatches = [];
        textSearchIndex = -1;
      });
      pdfTextSearcher.resetTextSearch();
      pdfTextSearcher.startTextSearch(value, caseInsensitive: true, goToFirstMatch: true);
      return;
    }

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Este arquivo não possui texto extraível. Em quadrinhos, use primeiro o OCR da página.')));
      return;
    }
    final matches = findTextOccurrences(text, value);
    setState(() {
      activeSearchQuery = value;
      textSearchMatches = matches;
      textSearchIndex = matches.isEmpty ? -1 : 0;
    });
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nenhuma ocorrência encontrada.')));
    } else {
      _goToTextMatch(0);
    }
  }
}

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.book, required this.onSave});
  final Book book;
  final Future<void> Function() onSave;
  @override State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  int index = 0;
  bool reveal = false;
  @override
  Widget build(BuildContext context) {
    final cards = widget.book.flashcards;
    if (cards.isEmpty) return Scaffold(appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')), body: const Center(child: Text('Selecione um trecho no leitor e crie seu primeiro flashcard.')));
    return Scaffold(
      appBar: AppBar(title: Text('Flashcards · ${widget.book.name}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          Text('${index + 1} de ${cards.length}'),
          const SizedBox(height: 20),
          Expanded(child: InkWell(
            onTap: () => setState(() => reveal = !reveal),
            child: Card(color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Center(child: Padding(padding: const EdgeInsets.all(28),
                child: Text(reveal ? cards[index].back : cards[index].front, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
              )),
            ),
          )),
          const SizedBox(height: 10),
          Text(reveal ? 'Resposta' : 'Toque no cartão para ver a resposta'),
          const SizedBox(height: 18),
          Row(children: [
            IconButton(tooltip: 'Excluir cartão', onPressed: () async { setState(() { cards.removeAt(index); if (cards.isNotEmpty) { index %= cards.length; } else { index = 0; } reveal = false; }); await widget.onSave(); }, icon: const Icon(Icons.delete_outline)),
            const Spacer(),
            if(cards.length > 1) FilledButton.icon(onPressed: () => setState(() { index = (index + 1) % cards.length; reveal = false; }), icon: const Icon(Icons.arrow_forward), label: const Text('Próximo')),
          ]),
        ]),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({required this.strokes,required this.page,this.active});
  final List<InkStroke> strokes;
  final int page;
  final InkStroke? active;
  @override
  void paint(Canvas canvas,Size size){
    final visible = [...strokes.where((s) => s.page == page), ?active];
    for(final stroke in visible){
      if(stroke.points.isEmpty)continue;
      final paint=Paint()..color=Color(stroke.color)..style=PaintingStyle.stroke..strokeWidth=stroke.width*(size.width/400).clamp(.7,1.5)..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
      if(stroke.points.length==1){canvas.drawCircle(Offset(stroke.points.first.dx*size.width,stroke.points.first.dy*size.height),paint.strokeWidth/2,paint..style=PaintingStyle.fill);continue;}
      final path=Path()..moveTo(stroke.points.first.dx*size.width,stroke.points.first.dy*size.height);
      for(final point in stroke.points.skip(1)){path.lineTo(point.dx*size.width,point.dy*size.height);}
      canvas.drawPath(path,paint);
    }
  }
  @override bool shouldRepaint(covariant _InkPainter oldDelegate)=>true;
}

class _VirtualPageInkPainter extends CustomPainter {
  _VirtualPageInkPainter({
    required this.strokes,
    required this.firstPage,
    required this.pageHeight,
    required this.pageOffset,
    this.active,
  });

  final List<InkStroke> strokes;
  final InkStroke? active;
  final int firstPage;
  final double pageHeight;
  final double pageOffset;

  @override
  void paint(Canvas canvas, Size size) {
    final visible = [
      ...strokes.where((stroke) =>
          stroke.page >= firstPage - 1 && stroke.page <= firstPage + 2),
      ?active,
    ];
    for (final stroke in visible) {
      if (stroke.points.isEmpty) continue;
      final yOffset = (stroke.page - firstPage) * pageHeight - pageOffset;
      final paint = Paint()
        ..color = Color(stroke.color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke.width * (size.width / 400).clamp(.7, 1.5)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      Offset pointPosition(Offset point) => Offset(
        point.dx * size.width,
        yOffset + point.dy * pageHeight,
      );
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          pointPosition(stroke.points.first),
          paint.strokeWidth / 2,
          paint..style = PaintingStyle.fill,
        );
      } else {
        final path = Path()..moveTo(
          pointPosition(stroke.points.first).dx,
          pointPosition(stroke.points.first).dy,
        );
        for (final point in stroke.points.skip(1)) {
          final position = pointPosition(point);
          path.lineTo(position.dx, position.dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VirtualPageInkPainter oldDelegate) => true;
}
