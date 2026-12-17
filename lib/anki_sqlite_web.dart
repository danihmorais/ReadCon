import 'package:flutter/services.dart';
import 'package:sqlite3/common.dart';
import 'package:sqlite3/wasm.dart';

Future<CommonSqlite3> loadApkgSqlite() async {
  final data = await rootBundle.load('assets/sqlite3.wasm');
  return WasmSqlite3.load(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
}
