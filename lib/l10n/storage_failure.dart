enum StorageFailure {
  archiveClosed,
  invalidDocumentBlock,
  documentSyncChange,
  missingLibraryDocument,
  documentLimit,
  invalidReadRange,
  incompleteStorage,
  incompleteDocument,
  documentReadFailure;

  static String Function(StorageFailure) translate = (failure) => failure.name;
  String get message => translate(this);
}
