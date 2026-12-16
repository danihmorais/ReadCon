import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

Future<String> recognizeComicImage(
  Uint8List bytes,
  String language, {
  required String fileExtension,
}) async {
  if (defaultTargetPlatform == TargetPlatform.windows) {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    ByteData? png;
    try {
      png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    } finally {
      frame.image.dispose();
      codec.dispose();
    }
    if (png == null) {
      throw const FormatException('Não foi possível preparar a imagem para OCR.');
    }
    return await const MethodChannel('app.readcon.reader/ocr')
            .invokeMethod<String>(
              'recognize',
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
            ) ??
        '';
  }

  final script = switch (language) {
    'chinese' => TextRecognitionScript.chinese,
    'japanese' => TextRecognitionScript.japanese,
    'korean' => TextRecognitionScript.korean,
    'devanagari' => TextRecognitionScript.devanagiri,
    _ => TextRecognitionScript.latin,
  };

  final extension = fileExtension.toLowerCase().replaceAll('.', '');
  final safeExtension = const {'png', 'jpg', 'jpeg', 'webp'}.contains(extension)
      ? extension
      : 'png';
  final file = File(
    '${Directory.systemTemp.path}${Platform.pathSeparator}readcon-ocr-${DateTime.now().microsecondsSinceEpoch}.$safeExtension',
  );
  final recognizer = TextRecognizer(script: script);
  try {
    await file.writeAsBytes(bytes, flush: true);
    final result = await recognizer.processImage(InputImage.fromFilePath(file.path));
    return result.text;
  } finally {
    await recognizer.close();
    if (await file.exists()) await file.delete();
  }
}
