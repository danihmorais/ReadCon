part of 'main.dart';

typedef _BookAudioIdentity = (String, String, String);

_BookAudioIdentity _bookAudioIdentity(Book book) =>
    (book.name, book.ext, book.pdfOriginalData ?? book.data);

void restoreAudioNotesFromLegacyBackup({
  required List<Book> restoredBooks,
  required List<Map<String, dynamic>> restoredBookPayloads,
  required Iterable<Book> localBooks,
}) {
  if (restoredBooks.length != restoredBookPayloads.length) {
    throw ArgumentError(
      'Restored books and their payloads must have matching lengths.',
    );
  }

  final localAudioNotes = {
    for (final book in localBooks)
      _bookAudioIdentity(book): List<BookAudioNote>.of(book.audioNotes),
  };

  for (var index = 0; index < restoredBooks.length; index++) {
    if (restoredBookPayloads[index].containsKey('audioNotes')) continue;

    final book = restoredBooks[index];
    final localNotes = localAudioNotes[_bookAudioIdentity(book)];
    if (localNotes != null) {
      book.audioNotes
        ..clear()
        ..addAll(localNotes);
    }
  }
}
