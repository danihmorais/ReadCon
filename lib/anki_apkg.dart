part of 'main.dart';

const _ankiDatabasePath = '/collection.anki2';
const _ankiMediaLimit = 100 * 1024 * 1024;

Future<Uint8List> buildAnkiApkg(List<FlashcardDeck> decks) async {
  final mediaFiles = <String, Uint8List>{};
  final mediaNames = <String, String>{};
  final archive = Archive();
  final models = <String, dynamic>{};
  final ankiDecks = <String, dynamic>{
    '1': _ankiDeckJson(1, 'Default', DateTime.now()),
  };
  final now = DateTime.now();
  var collectionDay = DateTime(now.year, now.month, now.day);
  for (final card in decks.expand((d) => d.cards)) {
    final due = card.dueAt?.toLocal();
    if (due != null && due.isBefore(collectionDay)) {
      collectionDay = DateTime(due.year, due.month, due.day);
    }
  }
  final collectionCreated = collectionDay.millisecondsSinceEpoch ~/ 1000;
  final modelIds = <String, int>{};
  final deckIds = <String, int>{};
  var nextModelId = 1000;
  var nextDeckId = 2;
  for (final deck in decks) {
    if (deck.cards.isEmpty && deck.inbox) continue;
    final deckId = nextDeckId++;
    deckIds[deck.id] = deckId;
    for (final isCloze in [false, true]) {
      if (!deck.cards.any((card) => card.isCloze == isCloze)) continue;
      final modelId = nextModelId++;
      final modelKey = '${deck.id}:${isCloze ? 'cloze' : 'basic'}';
      modelIds[modelKey] = modelId;
      models['$modelId'] = _ankiModelJson(
        modelId,
        deck.name,
        deck.frontTemplate,
        deck.backTemplate,
        now,
        isCloze: isCloze,
      );
    }
    ankiDecks['$deckId'] = {
      ..._ankiDeckJson(deckId, deck.pathIn(decks), now),
      if (deck.folder) 'readconFolder': true,
      if (!deck.folder && deck.cards.isEmpty) 'readconEmpty': true,
    };
  }

  final sqlite = await anki_sqlite.loadApkgSqlite();
  final vfs = InMemoryFileSystem(
    name: 'readcon-apkg-${DateTime.now().microsecondsSinceEpoch}',
  );
  sqlite.registerVirtualFileSystem(vfs);
  try {
    final db = sqlite.open(_ankiDatabasePath, vfs: vfs.name);
    try {
      _createAnkiSchema(db);
      db.execute('PRAGMA user_version = 11');
      db.execute(
        'UPDATE col SET crt = ?, mod = ?, scm = ?, ver = 11, conf = ?, '
        'models = ?, decks = ?, dconf = ?, tags = ? WHERE id = 1',
        [
          collectionCreated,
          now.millisecondsSinceEpoch ~/ 1000,
          now.millisecondsSinceEpoch,
          jsonEncode(_ankiCollectionConfig()),
          jsonEncode(models),
          jsonEncode(ankiDecks),
          jsonEncode({'1': _ankiDeckConfig(now)}),
          jsonEncode(_ankiTags(decks)),
        ],
      );

      var newCardDue = 0;
      final usedReviewIds = <int>{};
      final exportedGuids = <String>{};
      var nextNoteId = now.microsecondsSinceEpoch;
      var nextCardId = now.microsecondsSinceEpoch + 1000000;
      for (final deck in decks) {
        final deckId = deckIds[deck.id];
        if (deckId == null) continue;
        for (final card in deck.cards) {
          final modelKey = '${deck.id}:${card.isCloze ? 'cloze' : 'basic'}';
          final modelId = modelIds[modelKey];
          if (modelId == null) continue;
          final cardOrdinals = card.isCloze
              ? _ankiClozeOrdinals(card.front)
              : [0];
          if (cardOrdinals.isEmpty) {
            throw FormatException(appMessages.invalidClozeDetail(deck.name, card.front.characters.take(80)));
          }
          final noteId = nextNoteId++;
          final tags = card.tags.map(_encodeAnkiTag).toSet();
          final front = _addMediaMarkup(
            _ankiFieldHtml(card.front),
            card.media,
            mediaFiles,
            mediaNames,
            side: 'front',
          );
          final back = _addMediaMarkup(
            _ankiFieldHtml(_ankiBackField(card)),
            card.media,
            mediaFiles,
            mediaNames,
            side: 'back',
          );
          final fields = '$front\u001f$back';
          final checksum = _ankiFieldChecksum(front);
          db.execute(
            'INSERT INTO notes '
            '(id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data) '
            'VALUES (?, ?, ?, ?, -1, ?, ?, ?, ?, 0, ?)',
            [
              noteId,
              card.ankiGuid != null && card.ankiGuid!.isNotEmpty &&
                      exportedGuids.add(card.ankiGuid!)
                  ? card.ankiGuid!
                  : card.id,
              modelId,
              now.millisecondsSinceEpoch ~/ 1000,
              tags.isEmpty ? '' : ' ${tags.join(' ')} ',
              fields,
              _plainAnkiText(front),
              checksum,
              '',
            ],
          );

          final schedule = _ankiSchedule(card, collectionDay, newCardDue);
          for (final ordinal in cardOrdinals) {
            final cardId = nextCardId++;
            if (schedule.$1 == 0) newCardDue++;
            db.execute(
              'INSERT INTO cards '
              '(id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, '
              'reps, lapses, left, odue, odid, flags, data) '
              'VALUES (?, ?, ?, ?, ?, -1, ?, ?, ?, ?, ?, ?, ?, 0, 0, 0, 0, ?)',
              [
                cardId,
                noteId,
                deckId,
                ordinal,
                now.millisecondsSinceEpoch ~/ 1000,
                schedule.$1,
                schedule.$2,
                schedule.$3,
                card.intervalDays,
                (card.easeFactor * 1000).round(),
                ordinal == cardOrdinals.first ? card.reviewCount : 0,
                ordinal == cardOrdinals.first ? card.lapses : 0,
                '',
              ],
            );
            // The original answers belong to a single ReadCon card.
            if (ordinal != cardOrdinals.first) continue;
            for (final review in card.reviews) {
              var id = review.reviewedAt.millisecondsSinceEpoch;
              while (!usedReviewIds.add(id)) {
                id++;
              }
              db.execute(
                'INSERT INTO revlog '
                '(id, cid, usn, ease, ivl, lastIvl, factor, time, type) '
                'VALUES (?, ?, -1, ?, ?, 0, ?, ?, ?)',
                [
                  id,
                  cardId,
                  _ankiEase(review.rating),
                  _ankiReviewInterval(review.intervalSeconds),
                  (card.easeFactor * 1000).round(),
                  review.durationMs ?? 0,
                  review.rating == FlashcardRating.again ? 1 : 0,
                ],
              );
            }
          }
        }
      }
    } finally {
      db.close();
    }

    final dbBytes = vfs.fileData[_ankiDatabasePath];
    if (dbBytes == null || dbBytes.isEmpty) {
      throw StateError(appMessages.ankiDatabaseMissing);
    }
    archive.addFile(ArchiveFile('collection.anki2', dbBytes.length, dbBytes));
    final mediaMap = <String, String>{};
    var index = 0;
    for (final entry in mediaFiles.entries) {
      mediaMap['$index'] = entry.key;
      archive.addFile(ArchiveFile('$index', entry.value.length, entry.value));
      index++;
    }
    archive.addFile(
      ArchiveFile(
        'media',
        utf8.encode(jsonEncode(mediaMap)).length,
        utf8.encode(jsonEncode(mediaMap)),
      ),
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  } finally {
    sqlite.unregisterVirtualFileSystem(vfs);
  }
}

Future<List<FlashcardDeck>> parseAnkiApkg(Uint8List bytes) async {
  if (bytes.isEmpty) {
    throw FormatException(appMessages.emptyAnkiPackage);
  }
  late final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } on Object catch (error) {
    throw FormatException(
      appMessages.ankiArchiveInvalid(errorText(error)),
    );
  }
  final meta = archive.findFile('meta');
  final version = meta == null
      ? archive.findFile('collection.anki21b') != null
            ? 3
            : archive.findFile('collection.anki21') != null
            ? 2
            : 1
      : _parseProtoFields(meta.content)
                .where((field) => field.number == 1 && field.wireType == 0)
                .map((field) => field.value as int)
                .firstOrNull ??
            0;
  final collectionName = switch (version) {
    1 => 'collection.anki2',
    2 => 'collection.anki21',
    3 => 'collection.anki21b',
    _ => throw FormatException(appMessages.ankiVersionUnsupported(version)),
  };
  final collectionFile = archive.findFile(collectionName);
  if (collectionFile == null) {
    throw FormatException(appMessages.ankiMissingFile(collectionName));
  }
  var collectionBytes = Uint8List.fromList(collectionFile.content);
  if (version == 3) {
    collectionBytes = ZstdDecoder().decodeBytes(
      collectionBytes,
      maxOutputSize: _ankiMediaLimit,
    );
  }
  // WASM lacks WAL support and the native read-only VFS cannot open WAL
  // sidecar files. A checkpointed standalone database has the same pages
  // in both journal modes.
  if (collectionBytes.length >= 100 &&
      collectionBytes[18] == 2 &&
      collectionBytes[19] == 2 &&
      _bytesEqual(
        Uint8List.sublistView(collectionBytes, 0, 16),
        utf8.encode('SQLite format 3\x00'),
      )) {
    final wal = archive.findFile('$collectionName-wal');
    if (wal != null && wal.size > 0) {
      throw FormatException(
        appMessages.ankiWal,
      );
    }
    // Only change the private decompressed copy, never the original APKG.
    collectionBytes[18] = 1;
    collectionBytes[19] = 1;
  }
  final media = _readAnkiMedia(archive, version);
  final sqlite = await anki_sqlite.loadApkgSqlite();
  final vfs = InMemoryFileSystem(
    name: 'readcon-apkg-${DateTime.now().microsecondsSinceEpoch}',
  );
  sqlite.registerVirtualFileSystem(vfs);
  try {
    vfs.fileData[_ankiDatabasePath] = Uint8Buffer()..addAll(collectionBytes);
    final db = sqlite.open(
      _ankiDatabasePath,
      vfs: vfs.name,
      mode: OpenMode.readOnly,
    );
    try {
      // Anki's WITHOUT ROWID tables require unicase even for scans ordered
      // by numeric keys. We never compare names or write to Anki indexes.
      db.createCollation(
        name: 'unicase',
        function: (a, b) =>
            (a ?? '').toLowerCase().compareTo((b ?? '').toLowerCase()),
      );
      return _readAnkiCollection(db, media);
    } finally {
      db.close();
    }
  } on SqliteException catch (error) {
    throw FormatException(appMessages.invalidAnkiDatabase(errorText(error)));
  } finally {
    sqlite.unregisterVirtualFileSystem(vfs);
  }
}

void _createAnkiSchema(CommonDatabase db) {
  db.execute('''
CREATE TABLE col (
  id integer PRIMARY KEY, crt integer NOT NULL, mod integer NOT NULL,
  scm integer NOT NULL, ver integer NOT NULL, dty integer NOT NULL,
  usn integer NOT NULL, ls integer NOT NULL, conf text NOT NULL,
  models text NOT NULL, decks text NOT NULL, dconf text NOT NULL, tags text NOT NULL
);
CREATE TABLE notes (
  id integer PRIMARY KEY, guid text NOT NULL, mid integer NOT NULL,
  mod integer NOT NULL, usn integer NOT NULL, tags text NOT NULL,
  flds text NOT NULL, sfld text NOT NULL, csum integer NOT NULL,
  flags integer NOT NULL, data text NOT NULL
);
CREATE TABLE cards (
  id integer PRIMARY KEY, nid integer NOT NULL, did integer NOT NULL,
  ord integer NOT NULL, mod integer NOT NULL, usn integer NOT NULL,
  type integer NOT NULL, queue integer NOT NULL, due integer NOT NULL,
  ivl integer NOT NULL, factor integer NOT NULL, reps integer NOT NULL,
  lapses integer NOT NULL, left integer NOT NULL, odue integer NOT NULL,
  odid integer NOT NULL, flags integer NOT NULL, data text NOT NULL
);
CREATE TABLE revlog (
  id integer PRIMARY KEY, cid integer NOT NULL, usn integer NOT NULL,
  ease integer NOT NULL, ivl integer NOT NULL, lastIvl integer NOT NULL,
  factor integer NOT NULL, time integer NOT NULL, type integer NOT NULL
);
CREATE TABLE graves (usn integer NOT NULL, oid integer NOT NULL, type integer NOT NULL);
CREATE INDEX ix_notes_usn ON notes (usn);
CREATE INDEX ix_cards_usn ON cards (usn);
CREATE INDEX ix_revlog_usn ON revlog (usn);
CREATE INDEX ix_cards_nid ON cards (nid);
CREATE INDEX ix_cards_sched ON cards (did, queue, due);
CREATE INDEX ix_revlog_cid ON revlog (cid);
CREATE INDEX ix_notes_csum ON notes (csum);
INSERT INTO col VALUES (1, 0, 0, 0, 11, 0, 0, 0, '{}', '{}', '{}', '{}', '{}');
''');
}

Map<String, dynamic> _ankiModelJson(
  int id,
  String name,
  String frontTemplate,
  String backTemplate,
  DateTime now, {
  required bool isCloze,
}) {
  Map<String, dynamic> field(String fieldName, int order) => {
    'name': fieldName,
    'ord': order,
    'sticky': false,
    'rtl': false,
    'font': 'Arial',
    'size': 20,
    'media': <String>[],
  };
  final fieldNames = isCloze ? ['Text', 'Back Extra'] : ['Front', 'Back'];
  final questionTemplate = isCloze ? '{{cloze:Text}}' : frontTemplate;
  final answerTemplate = isCloze
      ? '{{cloze:Text}}<hr id="answer">{{Back Extra}}'
      : backTemplate;
  return {
    'id': id,
    'name': 'ReadCon - $name${isCloze ? ' (Cloze)' : ''}',
    'type': isCloze ? 1 : 0,
    'mod': now.millisecondsSinceEpoch ~/ 1000,
    'usn': -1,
    'sortf': 0,
    'did': null,
    'tmpls': [
      {
        'name': 'Card 1',
        'ord': 0,
        'qfmt': questionTemplate,
        'afmt': answerTemplate,
        'did': null,
        'bqfmt': '',
        'bafmt': '',
      },
    ],
    'flds': [field(fieldNames[0], 0), field(fieldNames[1], 1)],
    'css': '.card { font-family: Arial; font-size: 20px; text-align: center; }',
    'latexPre': '',
    'latexPost': '',
    'req': [
      [
        0,
        isCloze ? 'any' : 'all',
        [0],
      ],
    ],
    'vers': <int>[],
  };
}

Map<String, dynamic> _ankiDeckJson(int id, String name, DateTime now) => {
  'id': id,
  'name': name,
  'mod': now.millisecondsSinceEpoch ~/ 1000,
  'usn': -1,
  'lrnToday': [0, 0],
  'revToday': [0, 0],
  'newToday': [0, 0],
  'timeToday': [0, 0],
  'collapsed': false,
  'browserCollapsed': false,
  'desc': '',
  'dyn': 0,
  'conf': 1,
  'extendNew': 10,
  'extendRev': 50,
};

Map<String, dynamic> _ankiDeckConfig(DateTime now) => {
  'id': 1,
  'name': 'Default',
  'mod': now.millisecondsSinceEpoch ~/ 1000,
  'usn': -1,
  'maxTaken': 60,
  'autoplay': true,
  'timer': 0,
  'replayq': true,
  'new': {
    'delays': [1, 10],
    'ints': [1, 4],
    'initialFactor': 2500,
    'order': 1,
    'perDay': 20,
    'bury': true,
  },
  'rev': {
    'perDay': 200,
    'ease4': 1.3,
    'fuzz': 0.05,
    'ivlFct': 1,
    'maxIvl': 36500,
    'minSpace': 1,
    'hardFactor': 1.2,
    'bury': true,
  },
  'lapse': {
    'delays': [10],
    'mult': 0,
    'minInt': 1,
    'leechFails': 8,
    'leechAction': 0,
  },
};

Map<String, dynamic> _ankiCollectionConfig() => {
  'activeDecks': [1],
  'curDeck': 1,
  'curModel': null,
  'newSpread': 0,
  'timeLim': 0,
  'nextPos': 1,
  'sortType': 'noteFld',
  'sortBackwards': false,
  'addToCur': true,
};

// Anki separates tags with whitespace. Escape the prefix too so our own
// literal tags remain distinct from encoded tags after a round trip.
const _ankiTagPrefix = 'rc-tag~';

String _encodeAnkiTag(String value) =>
    value.startsWith(_ankiTagPrefix) || value.contains(RegExp(r'\s'))
        ? _ankiTagPrefix + Uri.encodeComponent(value)
        : value;

String _decodeAnkiTag(String value) {
  if (!value.startsWith(_ankiTagPrefix)) return value;
  try {
    final decoded = Uri.decodeComponent(value.substring(_ankiTagPrefix.length));
    if (_encodeAnkiTag(decoded) == value) return decoded;
  } on ArgumentError {
    return value;
  } on FormatException {
    return value;
  }
  return value;
}

Map<String, int> _ankiTags(List<FlashcardDeck> decks) => {
  for (final tag
      in decks.expand((deck) => deck.cards).expand((card) => card.tags))
    _encodeAnkiTag(tag): 0,
};

(int, int, int) _ankiSchedule(
  BookFlashcard card,
  DateTime collectionDay,
  int newDue,
) {
  if (card.isNew) {
    return (0, card.suspended ? -1 : 0, newDue);
  }
  if (card.intervalDays == 0 && card.dueAt != null) {
    return (
      1,
      card.suspended ? -1 : 1,
      card.dueAt!.millisecondsSinceEpoch ~/ 1000,
    );
  }
  final due = card.dueAt;
  if (due == null) return (2, card.suspended ? -1 : 2, card.intervalDays);
  final local = due.toLocal();
  final dayOffset = DateTime.utc(local.year, local.month, local.day)
      .difference(DateTime.utc(collectionDay.year, collectionDay.month, collectionDay.day))
      .inDays;
  return (2, card.suspended ? -1 : 2, dayOffset);
}

int _ankiEase(FlashcardRating rating) => switch (rating) {
  FlashcardRating.again => 1,
  FlashcardRating.hard => 2,
  FlashcardRating.good => 3,
  FlashcardRating.easy => 4,
};

int _ankiFieldChecksum(String value) {
  final digest = sha1.convert(utf8.encode(_plainAnkiText(value))).toString();
  return int.parse(digest.substring(0, 8), radix: 16);
}

String _plainAnkiText(String value) => value
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .trim();

String _ankiEscapeText(String value) => value
    .replaceAll(
      RegExp(r'&(?!(?:amp|lt|gt|quot|apos|nbsp|#\d+|#x[0-9a-fA-F]+);)'),
      '&amp;',
    )
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll(RegExp(r'\r\n|\r|\n'), '<br>');

// The ReadCon answer template adds this prefix when a cloze is rendered.
// Keep the complete answer for study and export only its extra field.
String _ankiBackField(BookFlashcard card) {
  if (!card.isCloze) return card.back;
  final prefix = '${card.displayFront(reveal: true)}<hr id="answer">';
  return card.back.startsWith(prefix) ? card.back.substring(prefix.length) : card.back;
}

String _ankiFieldHtml(String value) {
  final tagPattern = RegExp(
    r'<(?:/?([A-Za-z][A-Za-z0-9:-]*)(?:\s+[^<>]*?)?\s*/?)>',
  );
  if (!value.contains('<')) return _ankiEscapeText(value);
  const unpaired = {
    'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link',
    'meta', 'param', 'source', 'track', 'wbr', 'p', 'li', 'td', 'th', 'tr',
  };
  final matches = tagPattern.allMatches(value).toList();
  final closing = {
    for (final match in matches)
      if (match[0]!.startsWith('</')) match[1]!.toLowerCase(),
  };
  final result = StringBuffer();
  var offset = 0;
  for (final match in matches) {
    final name = match[1]!.toLowerCase();
    if (!unpaired.contains(name) && !closing.contains(name) &&
        !match[0]!.endsWith('/>')) {
      continue;
    }
    result.write(_ankiEscapeText(value.substring(offset, match.start)));
    result.write(match.group(0));
    offset = match.end;
  }
  result.write(_ankiEscapeText(value.substring(offset)));
  return result.toString();
}

typedef _Cloze = ({int start, int end, int ordinal, String answer});

Iterable<_Cloze> _clozes(String text) sync* {
  final marker = RegExp(r'\{\{c(\d+)::');
  var cursor = 0;
  for (final match in marker.allMatches(text)) {
    if (match.start < cursor) continue;
    final ordinal = int.tryParse(match[1]!) ?? 0;
    var depth = 0;
    int? hint;
    for (var i = match.end; i < text.length - 1; i++) {
      if (text[i] == '{') {
        depth++;
      } else if (text[i] == '}' && depth > 0) {
        depth--;
      } else if (depth == 0 && text.startsWith('::', i)) {
        hint ??= i;
      } else if (depth == 0 && text.startsWith('}}', i)) {
        final answer = text.substring(match.end, hint ?? i);
        cursor = i + 2;
        if (ordinal > 0 && answer.trim().isNotEmpty) {
          yield (start: match.start, end: cursor, ordinal: ordinal, answer: answer);
        }
        break;
      }
    }
    if (cursor <= match.start) break;
  }
}

List<int> _ankiClozeOrdinals(String text) =>
    _clozes(text).map((c) => c.ordinal - 1).toSet().toList()..sort();

String _renderClozes(String text, {required bool reveal, int? ordinal}) {
  final result = StringBuffer();
  var start = 0;
  for (final part in _clozes(text)) {
    result.write(text.substring(start, part.start));
    if (reveal || (ordinal != null && part.ordinal != ordinal)) {
      result.write(part.answer);
    } else {
      result.write(ordinal == null ? '[...]' : text.substring(part.start, part.end));
    }
    start = part.end;
  }
  return (result..write(text.substring(start))).toString();
}

List<BookFlashcard> splitClozeCards(BookFlashcard card) {
  if (!card.isCloze) return [card];
  final ordinals = _ankiClozeOrdinals(card.front);
  if (ordinals.length < 2) return [card];
  return [
    for (final (index, ordinal) in ordinals.indexed)
      BookFlashcard.fromJson({
        if (index == 0) ...card.toJson() else ...{
          'type': card.type, 'back': card.back, 'tags': card.tags,
          'media': card.media.map((m) => m.toJson()).toList(),
        },
        'front': _selectCloze(card.front, ordinal + 1, false),
      }),
  ];
}

int _ankiReviewInterval(int intervalSeconds) {
  if (intervalSeconds <= 0) return 0;
  if (intervalSeconds < Duration.secondsPerDay) return -intervalSeconds;
  return (intervalSeconds / Duration.secondsPerDay).round();
}

int _flashcardReviewIntervalSeconds(int ankiInterval) =>
    ankiInterval < 0 ? -ankiInterval : ankiInterval * Duration.secondsPerDay;

final _ankiMediaReference = RegExp(
  r'''(?:src|href)\s*=\s*['"]([^'"]+)['"]|\[sound:([^\]]+)\]|(?:src|href)\s*=\s*([^\s"'=<>\x60]+)''',
  caseSensitive: false,
);

String _addMediaMarkup(
  String source,
  List<FlashcardMedia> attachments,
  Map<String, Uint8List> mediaFiles,
  Map<String, String> mediaNames, {
  required String side,
}) {
  if (attachments.isEmpty) return source;
  final references = <String, String>{};
  final extra = StringBuffer();
  final referenced = _ankiMediaReference.allMatches(source)
      .map((match) => (match.group(1) ?? match.group(3) ?? match.group(2)!).trim())
      .toSet();
  for (final attachment in attachments) {
    final original = attachment.name;
    final bytes = base64Decode(attachment.data);
    final existingName = mediaNames[original];
    late String name;
    if (existingName != null &&
        mediaFiles[existingName] != null &&
        _bytesEqual(mediaFiles[existingName]!, bytes)) {
      name = existingName;
    } else {
      final safeName = _safeAnkiMediaName(original);
      name = safeName;
      var suffix = 2;
      while (mediaFiles.containsKey(name) &&
          !_bytesEqual(mediaFiles[name]!, bytes)) {
        name = _numberedMediaName(safeName, suffix++);
      }
      mediaNames[original] = name;
      mediaFiles[name] = bytes;
    }
    if (referenced.contains(original)) {
      references[original] = name;
    } else if (attachment.side == 'both' || attachment.side == side) {
      if (attachment.mimeType.startsWith('image/')) {
        extra.write('<br><img src="$name">');
      } else if (attachment.mimeType.startsWith('audio/')) {
        extra.write('<br>[sound:$name]');
      }
    }
  }
  // Rewrite only actual references, once. A generated suffix may itself
  // be the original filename of a different attachment.
  final field = source.replaceAllMapped(_ankiMediaReference, (match) {
    final original = match.group(1) ?? match.group(3) ?? match.group(2)!;
    final name = references[original.trim()];
    final token = match.group(0)!;
    if (name == null) return token;
    final end = token.length - (match.group(3) == null ? 1 : 0);
    return token.replaceRange(end - original.length, end, name);
  });
  return '$field$extra';
}

String _safeAnkiMediaName(String name) {
  final leaf = name.replaceAll('\\', '/').split('/').last.trim();
  final safe = leaf.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_');
  if (safe.isEmpty || safe == '.' || safe == '..') return 'attachment';
  return safe;
}

String _numberedMediaName(String name, int suffix) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0) return '$name-$suffix';
  return '${name.substring(0, dot)}-$suffix${name.substring(dot)}';
}

bool _bytesEqual(Uint8List left, Uint8List right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

List<FlashcardDeck> _readAnkiCollection(
  CommonDatabase db,
  Map<String, Uint8List> media,
) {
  final col = db.select('SELECT crt, models, decks FROM col LIMIT 1');
  if (col.isEmpty) throw FormatException(appMessages.missingAnkiMetadata);
  final creationSeconds = (col.first['crt'] as num?)?.toInt() ?? 0;
  final creationDate = creationSeconds > 0
      ? DateTime.fromMillisecondsSinceEpoch(creationSeconds * 1000)
      : DateTime.now();
  final models = _jsonMap(col.first['models']);
  if (db.select("SELECT 1 FROM sqlite_master WHERE type='table' AND name='notetypes'").isNotEmpty) {
    // Some exports retain fields and templates for removed note types.
    // Only attach metadata to types actually declared in this collection.
    final modernModels = <String, Map<String, Object?>>{};
    for (final row in db.select('SELECT id, config FROM notetypes')) {
      final id = row['id'];
      final config = _parseProtoFields(row['config'] as Uint8List);
      final kind = config.where((f) => f.number == 1 && f.wireType == 0).firstOrNull;
      modernModels['$id'] = {
        'type': kind?.value ?? 0,
        'flds': <Map<String, Object?>>[],
        'tmpls': <Map<String, Object?>>[],
      };
    }
    for (final row in db.select('SELECT ntid, name FROM fields ORDER BY ntid, ord')) {
      final model = modernModels[row['ntid'].toString()];
      if (model == null) continue;
      (model['flds'] as List).add({'name': row['name']});
    }
    for (final row in db.select('SELECT ntid, config FROM templates ORDER BY ntid, ord')) {
      final model = modernModels[row['ntid'].toString()];
      if (model == null) continue;
      final config = _parseProtoFields(row['config'] as Uint8List);
      String format(int number) {
        final field = config.where((f) => f.number == number && f.wireType == 2).firstOrNull;
        return field == null ? '' : utf8.decode(field.value as Uint8List);
      }
      (model['tmpls'] as List).add({'qfmt': format(1), 'afmt': format(2)});
    }
    models.addAll(modernModels);
  }
  final deckEntries = _jsonMap(col.first['decks']);
  try {
    for (final row in db.select('SELECT id, name FROM decks')) {
      deckEntries[row['id'].toString()] = {
        'id': row['id'],
        'name': row['name'],
      };
    }
  } on SqliteException {
    // Legacy package schemas keep deck metadata in col.decks.
  }
  final decksById = <int, FlashcardDeck>{};
  final notes = <int, Map<String, dynamic>>{};
  for (final row in db.select('SELECT id, guid, mid, tags, flds FROM notes')) {
    notes[(row['id'] as num).toInt()] = row;
  }
  final cardRows = db.select(
    'SELECT id, nid, did, odid, odue, ord, due, ivl, factor, reps, lapses, type, queue '
    'FROM cards ORDER BY id',
  );
  final reviewsByCard = <int, List<FlashcardReview>>{};
  try {
    for (final row in db.select(
      'SELECT * FROM revlog ORDER BY id',
    )) {
      final ease = (row['ease'] as num).toInt();
      if (ease < 1 || ease > 4) continue;
      final cardId = (row['cid'] as num).toInt();
      reviewsByCard
          .putIfAbsent(cardId, () => [])
          .add(
            FlashcardReview(
              durationMs: (row['time'] as num?)?.toInt(),
              rating: _flashcardRating(ease),
              reviewedAt: DateTime.fromMillisecondsSinceEpoch(
                (row['id'] as num).toInt(),
              ),
              intervalSeconds: _flashcardReviewIntervalSeconds(
                (row['ivl'] as num).toInt(),
              ),
            ),
          );
    }
  } on SqliteException {
    // Older package variants may omit the review log.
  }
  final result = <FlashcardDeck>[];
  int originalDeck(Map<String, dynamic> row) {
    final original = (row['odid'] as num?)?.toInt() ?? 0;
    return original != 0 ? original : (row['did'] as num).toInt();
  }
  final occupied = {for (final row in cardRows) originalDeck(row).toString()};
  final parents = <String>{};
  for (final info in deckEntries.values) {
    if (info is! Map || info['name'] is! String) continue;
    final parts = (info['name'] as String).split(RegExp(r'::|\x1f'));
    for (var i = 1; i < parts.length; i++) {
      parents.add(parts.take(i).join('::'));
    }
  }
  for (final entry in deckEntries.entries) {
    final info = entry.value;
    if (info is! Map || info['name'] is! String || occupied.contains(entry.key)) continue;
    final name = info['name'] as String;
    if (entry.key == '1' && name == 'Default') continue;
    if (info['dyn'] == 1 || info['dyn'] == true) continue;
    final folder = info['readconFolder'] == true ||
        parents.contains(name.replaceAll('\x1f', '::'));
    result.add(FlashcardDeck(name: name, type: folder ? 'folder' : 'basic'));
  }
  for (final cardRow in cardRows) {
    final noteId = (cardRow['nid'] as num).toInt();
    final note = notes[noteId];
    if (note == null) continue;
    final deckId = originalDeck(cardRow);
    final deckInfo = deckEntries[deckId.toString()];
    final deckName = (deckInfo is Map ? deckInfo['name'] : null)?.toString();
    final deck = decksById.putIfAbsent(deckId, () {
      final value = FlashcardDeck(
        name: deckName?.trim().isNotEmpty == true
            ? deckName!
            : '${appMessages.untitledDeck} $deckId',
      );
      result.add(value);
      return value;
    });
    final modelId = (note['mid'] as num).toInt();
    final model = models[modelId.toString()];
    final fields = (note['flds']?.toString() ?? '').split('\u001f');
    final fieldNames = model is Map ? model['flds'] : null;
    final namedFields = <String, String>{};
    if (fieldNames is List) {
      for (var index = 0; index < fieldNames.length; index++) {
        final field = fieldNames[index];
        if (field is Map && index < fields.length) {
          namedFields[field['name']?.toString() ?? 'Field$index'] =
              fields[index];
        }
      }
    }
    if (namedFields.isEmpty) {
      namedFields['Front'] = fields.isEmpty ? '' : fields[0];
      namedFields['Back'] = fields.length < 2 ? '' : fields[1];
    }
    final templates = model is Map ? model['tmpls'] : null;
    final cardOrdinal = (cardRow['ord'] as num?)?.toInt() ?? 0;
    final modelType = model is Map ? (model['type'] as num?)?.toInt() ?? 0 : 0;
    final templateOrdinal = modelType == 1 ? 0 : cardOrdinal;
    final template =
        templates is List &&
            templateOrdinal >= 0 &&
            templateOrdinal < templates.length
        ? templates[templateOrdinal]
        : null;
    if (template == null && (model != null || fields.length > 2 || cardOrdinal != 0)) {
      throw FormatException(appMessages.incompleteAnkiModel(modelId, cardOrdinal));
    }
    final clozeOrdinal = modelType == 1 ? cardOrdinal + 1 : null;
    final front = _renderAnkiTemplate(
      template is Map
          ? template['qfmt']?.toString() ?? '{{Front}}'
          : '{{Front}}',
      namedFields,
      note['tags']?.toString() ?? '',
      clozeOrdinal: clozeOrdinal,
    );
    final back = _renderAnkiTemplate(
      template is Map && template['afmt'] != '{{FrontSide}}<hr>{{Back}}'
          ? template['afmt']?.toString() ?? '{{Back}}'
          : '{{Back}}',
      namedFields,
      note['tags']?.toString() ?? '',
      frontSide: front,
      clozeOrdinal: clozeOrdinal,
      revealCloze: true,
    );
    final tags = (note['tags']?.toString() ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((tag) => tag.isNotEmpty)
        .map(_decodeAnkiTag)
        .toSet()
        .toList();
    final frontAttachments = _findCardMedia(front, media, side: 'front');
    final backAttachments = _findCardMedia(back, media, side: 'back');
    final frontNames = frontAttachments.map((item) => item.name).toSet();
    final backByName = {for (final item in backAttachments) item.name: item};
    final attachments = [
      for (final item in frontAttachments)
        FlashcardMedia(
          name: item.name,
          mimeType: item.mimeType,
          data: item.data,
          side: backByName.containsKey(item.name) ? 'both' : 'front',
        ),
      for (final item in backAttachments)
        if (!frontNames.contains(item.name)) item,
    ];
    final queue = (cardRow['queue'] as num?)?.toInt() ?? 0;
    final type = (cardRow['type'] as num?)?.toInt() ?? 0;
    final filtered = ((cardRow['odid'] as num?)?.toInt() ?? 0) != 0;
    final due = cardRow[filtered ? 'odue' : 'due'];
    final dueAt = due is num && due.isFinite
        ? ankiDueDate(creationDate, due.toInt(), queue, type, filtered: filtered)
        : null;
    final reviewCount = (cardRow['reps'] as num?)?.toInt() ?? 0;
    final factor = (cardRow['factor'] as num?)?.toDouble() ?? 2500;
    final history = reviewsByCard[(cardRow['id'] as num).toInt()] ?? <FlashcardReview>[];
    final importedReviews = <FlashcardReview>[];
    for (final (index, review) in history.indexed) {
      final prior = math.max(0, reviewCount - history.length) + index;
      importedReviews.add(FlashcardReview(
        rating: review.rating,
        reviewedAt: review.reviewedAt,
        durationMs: review.durationMs,
        intervalSeconds: review.intervalSeconds,
        before: {'reviewCount': prior},
      ));
    }
    deck.cards.add(
      BookFlashcard(
        front: front,
        back: back,
        type: modelType == 1 ? 'cloze' : 'basic',
        tags: tags,
        media: attachments,
        dueAt: dueAt,
        intervalDays: math.max(0, (cardRow['ivl'] as num?)?.toInt() ?? 0),
        easeFactor: factor / 1000,
        ankiGuid: note['guid']?.toString(),
        ankiOrdinal: cardOrdinal,
        reviewCount: reviewCount,
        lapses: (cardRow['lapses'] as num?)?.toInt() ?? 0,
        suspended: queue == -1 || type == -1,
        lastReviewedAt: importedReviews.isEmpty
            ? null
            : importedReviews.last.reviewedAt,
        reviews: importedReviews,
      ),
    );
  }
  return result;
}

DateTime? ankiDueDate(DateTime creation, int due, int queue, int type,
    {bool filtered = false}) {
  // Hidden and filtered learning cards lose the distinction between
  // intraday timestamps and interday offsets in their queue field.
  final hidden = filtered || queue < 0;
  final schedule = hidden ? type : queue;
  try {
    if (schedule == 1 || schedule == 3) {
      if (hidden ? due >= 100000000 : schedule == 1) {
        if (due.abs() > 8640000000000) return null;
        return DateTime.fromMillisecondsSinceEpoch(due * 1000);
      }
    } else if (schedule != 2) {
      return null;
    }
    if (due.abs() >= 100000000) return null;
    return DateTime(creation.year, creation.month, creation.day + due);
  } on ArgumentError {
    // Keep the card even when its schedule is outside Dart's date range.
    return null;
  }
}

String _renderAnkiTemplate(
  String template,
  Map<String, String> fields,
  String tags, {
  String frontSide = '',
  int? clozeOrdinal,
  bool revealCloze = false,
}) {
  final result = StringBuffer();
  final stack = <(String, bool)>[];
  var visible = true;
  var offset = 0;
  for (final match in RegExp(r'\{\{([^{}]+)\}\}').allMatches(template)) {
    if (visible) result.write(template.substring(offset, match.start));
    offset = match.end;
    final token = match.group(1)!.trim();
    if (token.startsWith('#') || token.startsWith('^')) {
      final name = token.substring(1).trim();
      stack.add((name, visible));
      final present = _ankiTemplateValue(name, fields, tags).trim().isNotEmpty;
      visible = visible && (token.startsWith('#') == present);
      continue;
    }
    if (token.startsWith('/')) {
      if (stack.isEmpty || stack.last.$1 != token.substring(1).trim()) {
        throw FormatException(appMessages.unbalancedAnkiTemplate);
      }
      visible = stack.removeLast().$2;
      continue;
    }
    if (!visible) continue;
    if (token == 'FrontSide') {
      result.write(frontSide);
      continue;
    }
    final pieces = token.split(':');
    if (!revealCloze && pieces.take(pieces.length - 1).any((f) => f.trim().toLowerCase() == 'type')) {
      result.write('_____');
      continue;
    }
    final name = pieces.last.trim();
    var value = _ankiTemplateValue(name, fields, tags);
    if (pieces.first.toLowerCase() == 'cloze' && clozeOrdinal != null) {
      value = _selectCloze(value, clozeOrdinal, revealCloze);
    }
    result.write(value);
  }
  if (stack.isNotEmpty) throw FormatException(appMessages.unclosedAnkiCondition);
  result.write(template.substring(offset));
  return result.toString();
}

String _ankiTemplateValue(
  String name,
  Map<String, String> fields,
  String tags,
) {
  if (name.toLowerCase() == 'tags') return tags.trim();
  return fields[name] ?? '';
}

String _selectCloze(String field, int ordinal, bool reveal) =>
    _renderClozes(field, ordinal: ordinal, reveal: reveal);

List<FlashcardMedia> _findCardMedia(
  String content,
  Map<String, Uint8List> media, {
  required String side,
}) {
  final referenced = <String>{};
  for (final match in _ankiMediaReference.allMatches(content)) {
    final name = (match.group(1) ?? match.group(3) ?? match.group(2) ?? '').trim();
    if (name.isNotEmpty) referenced.add(name);
  }
  return [
    for (final name in referenced)
      if (media[name] case final data?)
        FlashcardMedia(
          name: name,
          mimeType: _mediaMimeType(name),
          data: base64Encode(data),
          side: side,
        ),
  ];
}

Map<String, Uint8List> _readAnkiMedia(Archive archive, int version) {
  final file = archive.findFile('media');
  if (file == null) return {};
  var contents = Uint8List.fromList(file.content);
  if (version == 3) {
    contents = ZstdDecoder().decodeBytes(
      contents,
      maxOutputSize: _ankiMediaLimit,
    );
    final result = <String, Uint8List>{};
    var index = 0;
    for (final field in _parseProtoFields(contents)) {
      if (field.number != 1 ||
          field.wireType != 2 ||
          field.value is! Uint8List) {
        continue;
      }
      final entry = _parseProtoFields(field.value as Uint8List);
      final name = entry
          .where((item) => item.number == 1 && item.wireType == 2)
          .map(
            (item) =>
                utf8.decode(item.value as Uint8List, allowMalformed: true),
          )
          .firstOrNull;
      if (name != null) {
        final mediaFile = archive.findFile('$index');
        if (mediaFile != null) {
          result[name] = ZstdDecoder().decodeBytes(
            mediaFile.content,
            maxOutputSize: _ankiMediaLimit,
          );
        }
      }
      index++;
    }
    return result;
  }
  final decoded = jsonDecode(utf8.decode(contents));
  if (decoded is! Map) throw FormatException(appMessages.invalidAnkiMedia);
  final result = <String, Uint8List>{};
  for (final entry in decoded.entries) {
    final name = entry.value.toString();
    final mediaFile = archive.findFile(entry.key.toString());
    if (mediaFile != null) {
      result[name] = Uint8List.fromList(mediaFile.content);
    }
  }
  return result;
}

String _mediaMimeType(String name) {
  final extension = name.split('.').last.toLowerCase();
  return switch (extension) {
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'gif' => 'image/gif',
    'webp' => 'image/webp',
    'svg' => 'image/svg+xml',
    'webm' => 'audio/webm',
    'mp3' => 'audio/mpeg',
    'wav' => 'audio/wav',
    'ogg' || 'opus' => 'audio/ogg',
    'm4a' => 'audio/mp4',
    'aac' => 'audio/aac',
    'flac' => 'audio/flac',
    'mp4' => 'video/mp4',
    _ => 'application/octet-stream',
  };
}

Map<String, dynamic> _jsonMap(Object? value) {
  if (value is String && value.isNotEmpty) {
    final decoded = jsonDecode(value);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  }
  return {};
}

FlashcardRating _flashcardRating(int ease) => switch (ease) {
  1 => FlashcardRating.again,
  2 => FlashcardRating.hard,
  4 => FlashcardRating.easy,
  _ => FlashcardRating.good,
};

class _ProtoField {
  const _ProtoField(this.number, this.wireType, this.value);
  final int number;
  final int wireType;
  final Object value;
}

List<_ProtoField> _parseProtoFields(List<int> bytes) {
  final result = <_ProtoField>[];
  var offset = 0;
  while (offset < bytes.length) {
    final key = _readProtoVarint(bytes, offset);
    offset = key.$2;
    final number = key.$1 >> 3;
    final wireType = key.$1 & 7;
    switch (wireType) {
      case 0:
        final value = _readProtoVarint(bytes, offset);
        result.add(_ProtoField(number, wireType, value.$1));
        offset = value.$2;
      case 1:
        if (offset + 8 > bytes.length) {
          throw FormatException(appMessages.invalidProtobufField);
        }
        result.add(
          _ProtoField(
            number,
            wireType,
            Uint8List.fromList(bytes.sublist(offset, offset + 8)),
          ),
        );
        offset += 8;
      case 2:
        final length = _readProtoVarint(bytes, offset);
        offset = length.$2;
        final end = offset + length.$1;
        if (end > bytes.length) {
          throw FormatException(appMessages.invalidProtobufLength);
        }
        result.add(
          _ProtoField(
            number,
            wireType,
            Uint8List.fromList(bytes.sublist(offset, end)),
          ),
        );
        offset = end;
      case 5:
        if (offset + 4 > bytes.length) {
          throw FormatException(appMessages.invalidProtobufField);
        }
        result.add(
          _ProtoField(
            number,
            wireType,
            Uint8List.fromList(bytes.sublist(offset, offset + 4)),
          ),
        );
        offset += 4;
      default:
        throw FormatException(appMessages.invalidProtobufEncoding);
    }
  }
  return result;
}

(int, int) _readProtoVarint(List<int> bytes, int start) {
  var result = 0;
  var shift = 0;
  var offset = start;
  while (offset < bytes.length && shift < 64) {
    final byte = bytes[offset++];
    result |= (byte & 0x7f) << shift;
    if ((byte & 0x80) == 0) return (result, offset);
    shift += 7;
  }
  throw FormatException(appMessages.invalidProtobufValue);
}
