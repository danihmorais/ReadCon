import 'package:idb_shim/idb_shim.dart';

Future<IdbFactory> createDocumentStorageFactory() async =>
    newIdbFactoryMemory();
