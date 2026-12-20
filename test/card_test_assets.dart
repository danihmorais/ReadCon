import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void configureCardTests() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) return;
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (message) async {
          final key = utf8.decode(
            message!.buffer.asUint8List(
              message.offsetInBytes,
              message.lengthInBytes,
            ),
          );
          if (key != 'assets/sqlite3.wasm') return null;
          final bytes = await http
              .readBytes(Uri.base.resolve('assets/$key'))
              .timeout(const Duration(seconds: 10));
          return ByteData.sublistView(bytes);
        });
  });
}
