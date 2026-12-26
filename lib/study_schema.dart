part of 'main.dart';

class StudySchema {
  static const version = 2;

  static Map<String, dynamic> migrate(Map<String, dynamic> source) {
    final data = Map<String, dynamic>.of(source);
    var current = data.containsKey('schemaVersion') ? data['schemaVersion'] : 1;
    if (current is! int || current < 1 || current > version) {
      throw FormatException(appMessages.unsupportedStudySchema);
    }
    while (current < version) {
      switch (current) {
        case 1:
          data['flashcardDecks'] ??= <dynamic>[];
          data['unreadableDeckEntries'] ??= <String>[];
          current = 2;
        default:
          throw FormatException(appMessages.missingStudyMigration);
      }
    }
    data['schemaVersion'] = current;
    return data;
  }
}
