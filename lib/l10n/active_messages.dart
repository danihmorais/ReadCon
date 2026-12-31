import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'storage_failure.dart';

AppLocalizations _messages = lookupAppLocalizations(const Locale('pt'));
AppLocalizations get appMessages => _messages;

void useAppMessages(AppLocalizations strings) {
  _messages = strings;
  StorageFailure.translate = (failure) => switch (failure) {
    StorageFailure.archiveClosed => strings.archiveClosed,
    StorageFailure.invalidDocumentBlock => strings.invalidDocumentBlock,
    StorageFailure.documentSyncChange => strings.documentSyncChange,
    StorageFailure.missingLibraryDocument => strings.missingLibraryDocument,
    StorageFailure.documentLimit => strings.documentLimit,
    StorageFailure.invalidReadRange => strings.invalidReadRange,
    StorageFailure.incompleteStorage => strings.incompleteStorage,
    StorageFailure.incompleteDocument => strings.incompleteDocument,
    StorageFailure.documentReadFailure => strings.documentReadFailure,
  };
}
