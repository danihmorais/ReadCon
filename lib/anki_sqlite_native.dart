import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart' as native;

Future<CommonSqlite3> loadApkgSqlite() async => native.sqlite3;
