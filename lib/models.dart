part of 'main.dart';

class PdfHighlightBox {
  PdfHighlightBox({
    this.rangeText,
    this.offset,
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.left,
    required this.bottom,
    required this.right,
    required this.top,
  });
  final String? rangeText;
  final int? offset;
  final int page;
  final double pageWidth, pageHeight, left, bottom, right, top;
  Map<String, dynamic> toJson() => {
    if (offset != null) 'offset': offset,
    if (rangeText != null) 'rangeText': rangeText,
    'page': page,
    'pageWidth': pageWidth,
    'pageHeight': pageHeight,
    'left': left,
    'bottom': bottom,
    'right': right,
    'top': top,
  };
  factory PdfHighlightBox.fromJson(Map<String, dynamic> j) => PdfHighlightBox(
    offset: j['offset'] as int?,
    rangeText: j['rangeText'] as String?,
    page: j['page'],
    pageWidth: (j['pageWidth'] as num).toDouble(),
    pageHeight: (j['pageHeight'] as num).toDouble(),
    left: (j['left'] as num).toDouble(),
    bottom: (j['bottom'] as num).toDouble(),
    right: (j['right'] as num).toDouble(),
    top: (j['top'] as num).toDouble(),
  );
}

class BookHighlight {
  BookHighlight({
    required this.start,
    required this.end,
    required this.quote,
    this.color = 0xffffeb3b,
    this.note = '',
    this.style = 'textHighlight',
    List<PdfHighlightBox>? pdfBoxes,
  }) : pdfBoxes = List.of(pdfBoxes ?? const []);
  final int start, end;
  String quote;
  int color;
  String note, style;
  final List<PdfHighlightBox> pdfBoxes;
  Map<String, dynamic> toJson() => {
    'start': start,
    'end': end,
    'quote': quote,
    'color': color,
    'note': note,
    'style': style,
    'pdfBoxes': pdfBoxes.map((e) => e.toJson()).toList(),
  };
  factory BookHighlight.fromJson(Map<String, dynamic> j) => BookHighlight(
    start: (j['start'] as num).toInt(),
    end: (j['end'] as num).toInt(),
    quote: j['quote'] as String,
    color: (j['color'] as num).toInt(),
    note: j['note'] as String? ?? '',
    style: j['style'] as String? ?? 'textHighlight',
    pdfBoxes: (j['pdfBoxes'] as List)
        .map((e) => PdfHighlightBox.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
  );
}

class BookImage {
  BookImage({
    required this.name,
    required this.page,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.data,
    this.rotation = 0,
  });
  final String name, data;
  final int page;
  final double x, y, width, height, rotation;

  BookImage copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    double? rotation,
  }) => BookImage(
    name: name,
    page: page,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    height: height ?? this.height,
    data: data,
    rotation: rotation ?? this.rotation,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'page': page,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'data': data,
  };
  factory BookImage.fromJson(Map<String, dynamic> j) => BookImage(
    name: j['name'] as String,
    page: j['page'],
    x: (j['x'] as num).toDouble(),
    y: (j['y'] as num).toDouble(),
    width: (j['width'] as num).toDouble(),
    height: (j['height'] as num).toDouble(),
    data: j['data'],
    rotation: (j['rotation'] as num).toDouble(),
  );
}

class BookTextAnnotation {
  BookTextAnnotation({
    required this.page,
    required this.pageWidth,
    required this.pageHeight,
    required this.x,
    required this.y,
    required this.width,
    required this.fontSize,
    required this.text,
    this.color = 0xff202020,
    this.rotation = 0,
  });

  final int page;
  final double pageWidth, pageHeight, x, y, width, fontSize, rotation;
  final String text;
  final int color;

  BookTextAnnotation copyWith({
    double? x,
    double? y,
    double? width,
    double? fontSize,
    double? rotation,
    String? text,
    int? color,
  }) => BookTextAnnotation(
    page: page,
    pageWidth: pageWidth,
    pageHeight: pageHeight,
    x: x ?? this.x,
    y: y ?? this.y,
    width: width ?? this.width,
    fontSize: fontSize ?? this.fontSize,
    text: text ?? this.text,
    color: color ?? this.color,
    rotation: rotation ?? this.rotation,
  );

  Map<String, dynamic> toJson() => {
    'page': page,
    'pageWidth': pageWidth,
    'pageHeight': pageHeight,
    'x': x,
    'y': y,
    'width': width,
    'fontSize': fontSize,
    'text': text,
    'color': color,
    'rotation': rotation,
  };

  factory BookTextAnnotation.fromJson(Map<String, dynamic> json) =>
      BookTextAnnotation(
        page: (json['page'] as num).toInt(),
        pageWidth: (json['pageWidth'] as num).toDouble(),
        pageHeight: (json['pageHeight'] as num).toDouble(),
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
        width: (json['width'] as num).toDouble(),
        fontSize: (json['fontSize'] as num?)?.toDouble() ?? 18,
        text: (json['text'] ?? '').toString(),
        color: (json['color'] as num?)?.toInt() ?? 0xff202020,
        rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
      );
}

class _DriveResponse {
  const _DriveResponse(
    this.statusCode,
    this.body,
    this.etag,
    this.location, [
    this.range,
  ]);
  final String? range;
  final int statusCode;
  final Uint8List body;
  final String? etag;
  final String? location;
  String get text => utf8.decode(body, allowMalformed: true);
}

class BookFlashcard {
  BookFlashcard({
    required this.front,
    required this.back,
    this.fields,
    this.templateId,
    this.fsrsState,
    this.updatedAt,
    String? id,
    this.type = 'basic',
    List<String>? tags,
    List<FlashcardMedia>? media,
    this.dueAt,
    this.intervalDays = 0,
    double easeFactor = 2.5,
    this.ankiGuid,
    this.ankiOrdinal = 0,
    this.reviewCount = 0,
    this.lapses = 0,
    this.suspended = false,
    this.favorite = false,
    this.lastReviewedAt,
    List<FlashcardReview>? reviews,
    DateTime? createdAt,
  }) : easeFactor = easeFactor <= 0 || !easeFactor.isFinite
           ? 2.5
           : math.max(1.3, easeFactor),
       id = id ?? _newFlashcardId(),
       tags = tags ?? [],
       media = media ?? [],
       reviews = reviews ?? [],
       createdAt = createdAt ?? DateTime.now();
  Map<String, String>? fields;
  String? templateId;
  Map<String, Object?>? fsrsState;
  DateTime? updatedAt;
  final String id;
  String front, back;
  String type;
  final List<String> tags;
  final List<FlashcardMedia> media;
  DateTime? dueAt;
  int intervalDays;
  double easeFactor;
  final String? ankiGuid;
  final int ankiOrdinal;
  int reviewCount;
  int lapses;
  bool suspended;
  bool favorite;
  DateTime? lastReviewedAt;
  final List<FlashcardReview> reviews;
  final DateTime createdAt;

  bool get isNew => reviewCount == 0 && dueAt == null;
  bool get isCloze => type == 'cloze';

  DateTime? get availableAt {
    final due = dueAt;
    if (due == null || intervalDays <= 0) return due;
    final local = due.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  bool isDue(DateTime now) =>
      !suspended && !(availableAt?.isAfter(now) ?? false);

  String displayFront({required bool reveal}) {
    if (!isCloze) return front;
    return _renderClozes(front, reveal: reveal);
  }

  void Function(BookFlashcard) _scheduleSnapshot() {
    final due = dueAt, last = lastReviewedAt;
    final interval = intervalDays, count = reviewCount, missed = lapses;
    final ease = easeFactor;
    final memory = fsrsState;
    return (card) {
      card.dueAt = due;
      card.lastReviewedAt = last;
      card.intervalDays = interval;
      card.reviewCount = count;
      card.lapses = missed;
      card.easeFactor = ease;
      card.fsrsState = memory;
    };
  }

  Map<String, Object?> _reviewState() => {
    'dueAt': dueAt?.millisecondsSinceEpoch,
    'intervalDays': intervalDays,
    'easeFactor': easeFactor,
    'reviewCount': reviewCount,
    'lapses': lapses,
    'lastReviewedAt': lastReviewedAt?.millisecondsSinceEpoch,
    if (fsrsState != null) 'fsrsState': Map.of(fsrsState!),
  };

  void scheduleReview(
    FlashcardRating rating,
    DateTime now, {
    Duration duration = Duration.zero,
    fs.Scheduler? scheduler,
    int maxIntervalDays = 365,
  }) {
    final before = _reviewState();
    final wasNew = isNew;
    var delay = Duration.zero;
    final isLearning = !wasNew && intervalDays == 0 && dueAt != null;
    if (scheduler != null) {
      final memory = memoryFor(this, now);
      final next = scheduler.reviewCard(
        memory, fs.Rating.values[rating.index],
        reviewDateTime: now.toUtc(), reviewDuration: duration.inMilliseconds,
      ).card;
      if (rating == FlashcardRating.again && memory.state == fs.State.review) {
        lapses++;
      }
      delay = next.due.difference(now);
      intervalDays = delay.inDays;
      fsrsState = next.toMap();
    } else if (wasNew || isLearning) {
      switch (rating) {
        case FlashcardRating.again:
          delay = const Duration(minutes: 1);
        case FlashcardRating.hard:
          delay = const Duration(minutes: 10);
        case FlashcardRating.good:
          intervalDays = 1;
          delay = const Duration(days: 1);
        case FlashcardRating.easy:
          intervalDays = 4;
          easeFactor = math.min(3.0, easeFactor + .15).toDouble();
          delay = const Duration(days: 4);
      }
    } else {
      switch (rating) {
        case FlashcardRating.again:
          intervalDays = 1;
          easeFactor = math.max(1.3, easeFactor - .2).toDouble();
          lapses++;
          delay = const Duration(days: 1);
        case FlashcardRating.hard:
          intervalDays = math
              .max(intervalDays + 1, (intervalDays * 1.2).round())
              .toInt();
          delay = Duration(days: intervalDays);
        case FlashcardRating.good:
          intervalDays = math
              .max(1, (intervalDays * easeFactor).round())
              .toInt();
          delay = Duration(days: intervalDays);
        case FlashcardRating.easy:
          intervalDays = math
              .max(1, (intervalDays * easeFactor * 1.3).round())
              .toInt();
          easeFactor = math.min(3.0, easeFactor + .15).toDouble();
          delay = Duration(days: intervalDays);
      }
    }
    if (scheduler == null) {
      fsrsState = null;
      if (intervalDays > 0) {
        intervalDays = intervalDays.clamp(1, maxIntervalDays.clamp(1, 36500));
        delay = Duration(days: intervalDays);
      }
    }
    dueAt = now.add(delay);
    reviewCount++;
    lastReviewedAt = now;
    updatedAt = now;
    reviews.add(
      ReviewLog(
        cardId: id,
        durationMs: duration.inMilliseconds,
        before: before,
        after: _reviewState(),
        rating: rating,
        reviewedAt: now,
        intervalSeconds: delay.inSeconds,
      ),
    );
  }

  Map<String, dynamic> toJson() => {
    if (ankiGuid != null) ...{'ankiGuid': ankiGuid, 'ankiOrdinal': ankiOrdinal},
    'fields': fields,
    'templateId': templateId,
    'fsrsState': fsrsState,
    'updatedAt': updatedAt?.millisecondsSinceEpoch,
    'id': id,
    'front': front,
    'back': back,
    'type': type,
    'tags': tags,
    'media': media.map((item) => item.toJson()).toList(),
    'dueAt': dueAt?.millisecondsSinceEpoch,
    'intervalDays': intervalDays,
    'easeFactor': easeFactor,
    'reviewCount': reviewCount,
    'lapses': lapses,
    'suspended': suspended,
    if (favorite) 'favorite': true,
    'lastReviewedAt': lastReviewedAt?.millisecondsSinceEpoch,
    'reviews': reviews.map((review) => review.toJson()).toList(),
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  factory BookFlashcard.fromJson(Map<String, dynamic> json) => BookFlashcard(
    fields: json['fields'] == null ? null : Map<String, String>.from(json['fields'] as Map),
    templateId: json['templateId']?.toString(),
    fsrsState: json['fsrsState'] == null ? null : Map<String, Object?>.from(json['fsrsState'] as Map),
    updatedAt: _dateFromJson(json['updatedAt']),
    id: json['id']?.toString(),
    front: json['front']?.toString() ?? '',
    back: json['back']?.toString() ?? '',
    type: json['type'] == 'cloze' ? 'cloze' : 'basic',
    tags: (json['tags'] as List? ?? []).map((tag) => tag.toString()).toList(),
    media: (json['media'] as List? ?? [])
        .map((item) => FlashcardMedia.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
    dueAt: _dateFromJson(json['dueAt']),
    intervalDays: (json['intervalDays'] as num?)?.toInt() ?? 0,
    ankiGuid: json['ankiGuid'] as String?,
    ankiOrdinal: (json['ankiOrdinal'] as num?)?.toInt() ?? 0,
    easeFactor: (json['easeFactor'] as num?)?.toDouble() ?? 2.5,
    reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    lapses: (json['lapses'] as num?)?.toInt() ?? 0,
    suspended: json['suspended'] == true,
    favorite: json['favorite'] == true,
    lastReviewedAt: _dateFromJson(json['lastReviewedAt']),
    reviews: (json['reviews'] as List? ?? [])
        .map(
          (review) =>
              FlashcardReview.fromJson(Map<String, dynamic>.from(review)),
        )
        .toList(),
    createdAt: _dateFromJson(json['createdAt']) ?? DateTime.now(),
  );
}

enum FlashcardRating { again, hard, good, easy }

DateTime? _dateFromJson(dynamic value) {
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt());
  }
  if (value is String) return DateTime.tryParse(value);
  return null;
}

String _newFlashcardId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${math.Random.secure().nextInt(0x7fffffff).toRadixString(36)}';

typedef FlashcardReview = ReviewLog;

class ReviewLog {
  const ReviewLog({
    this.cardId,
    this.durationMs,
    this.before,
    this.after,
    required this.rating,
    required this.reviewedAt,
    required this.intervalSeconds,
  });
  final String? cardId;
  final int? durationMs;
  final Map<String, Object?>? before;
  final Map<String, Object?>? after;
  final FlashcardRating rating;
  final DateTime reviewedAt;
  final int intervalSeconds;

  Map<String, dynamic> toJson() => {
    if (cardId != null) 'cardId': cardId,
    if (durationMs != null) 'durationMs': durationMs,
    if (before != null) 'before': before,
    if (after != null) 'after': after,
    'rating': rating.name,
    'reviewedAt': reviewedAt.millisecondsSinceEpoch,
    'intervalSeconds': intervalSeconds,
  };

  factory ReviewLog.fromJson(Map<String, dynamic> json) =>
      ReviewLog(
        cardId: json['cardId'] as String?,
        durationMs: json['durationMs'] as int?,
        before: _expandReview(json['before']),
        after: _expandReview(json['after']),
        rating: FlashcardRating.values.firstWhere(
          (rating) => rating.name == json['rating'],
          orElse: () => FlashcardRating.good,
        ),
        reviewedAt: _dateFromJson(json['reviewedAt']) ?? DateTime.now(),
        intervalSeconds: (json['intervalSeconds'] as num?)?.toInt() ?? 0,
      );
}

class FlashcardMedia {
  const FlashcardMedia({
    required this.name,
    required this.mimeType,
    required this.data,
    this.side = 'both',
  });
  final String name;
  final String mimeType;
  final String data;
  final String side;

  Map<String, dynamic> toJson() => {
    'name': name,
    'mimeType': mimeType,
    'data': data,
    'side': side,
  };

  factory FlashcardMedia.fromJson(Map<String, dynamic> json) => FlashcardMedia(
    name: json['name']?.toString() ?? 'image',
    mimeType: json['mimeType']?.toString() ?? 'image/jpeg',
    data: json['data']?.toString() ?? '',
    side: switch (json['side']) {
      'front' => 'front',
      'back' => 'back',
      _ => 'both',
    },
  );
}

class FlashcardDeck {
  FlashcardDeck({
    required this.name,
    this.parentId,
    Map<String, Object?>? settings,
    this.type = 'basic',
    String? id,
    this.description = '',
    this.frontTemplate = '{{Front}}',
    this.backTemplate = '{{FrontSide}}<hr>{{Back}}',
    List<BookFlashcard>? cards,
    DateTime? createdAt,
  }) : id = id ?? _newFlashcardId(),
       settings = settings ?? {},
       _cards = cards ?? [],
       createdAt = createdAt ?? DateTime.now();
  String? parentId;
  Map<String, Object?> settings;

  int _order(String key, int max) {
    final value = settings[key];
    return value is int && value >= 0 && value <= max ? value : 0;
  }

  int get cardOrder => _order('cardOrder', 3);
  int get gridColumn => _order('gridColumn', 4);
  bool get gridAscending => settings['gridAscending'] != false;

  String type;
  final String id;
  String name;
  String description;
  String frontTemplate;
  String backTemplate;
  List<BookFlashcard> _cards;
  List<BookFlashcard> Function()? _loadCards;
  String Function()? _savedRow;
  String? _savedMetadata;

  String? get deferredRow {
    if (loaded || _savedMetadata != jsonEncode(_metadata())) return null;
    return _savedRow?.call();
  }
  bool get loaded => _loadCards == null;
  Map<String,dynamic>? _summary;
  int _statsRevision = 0;
  void invalidateStats() => _statsRevision++;

  int _reviewRevision = -1;
  int _reviewLength = -1;
  DateTime? _reviewChecked;
  int? _reviewMillis;

  // Cache an absolute time, never a countdown. A past-due result only
  // remains valid while the clock moves forward.
  int? nextReviewMillis(DateTime now) {
    if (!loaded) return deferredDue;
    final checked = _reviewChecked;
    if (_reviewRevision == _statsRevision && _reviewLength == cards.length &&
        checked != null && !now.isBefore(checked)) {
      return _reviewMillis;
    }
    int? next;
    for (final card in cards) {
      if (card.isNew || card.suspended) continue;
      if (card.isDue(now)) {
        next = 0;
        break;
      }
      final due = card.availableAt!.millisecondsSinceEpoch;
      if (next == null || due < next) next = due;
    }
    _reviewRevision = _statsRevision;
    _reviewLength = cards.length;
    _reviewChecked = now;
    return _reviewMillis = next;
  }

  int get cardCount => _summary?['length'] as int? ?? cards.length;
  int? get deferredDue => _summary?['nextDue'] as int?;
  List<BookFlashcard> get cards {
    final load = _loadCards;
    if (load != null) {
      _cards = load();
      _loadCards = null;
      _savedRow = null;
      _savedMetadata = null;
      _summary = null;
    }
    return _cards;
  }

  factory FlashcardDeck.deferred(Map<String,dynamic> header, String Function() read,
      {void Function(String)? onInvalid}) {
    final deck = FlashcardDeck.fromJson(header);
    deck._summary = header;
    deck._savedRow = read;
    deck._savedMetadata = jsonEncode(deck._metadata());
    deck._loadCards = () {
      final raw = read();
      try {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['id'] != deck.id) throw StateError(appMessages.savedReviewDeckMismatch);
        final cards = <BookFlashcard>[];
        var damaged = false;
        for (final item in data['cards'] as List) {
          try {
            cards.add(BookFlashcard.fromJson(Map<String, dynamic>.from(item)));
          } catch (_) {
            if (onInvalid == null) rethrow;
            damaged = true;
          }
        }
        if (damaged) onInvalid?.call(raw);
        return cards;
      } catch (_) {
        if (onInvalid == null) rethrow;
        onInvalid(raw);
        return <BookFlashcard>[];
      }
    };
    return deck;
  }

  String header() {
    if (_summary != null && _savedMetadata == jsonEncode(_metadata())) return jsonEncode(_summary);
    final summary = DeckSummary(this, DateTime.now());
    return jsonEncode({
      ..._metadata(),
      'length': summary.length,
      'at': summary.at.millisecondsSinceEpoch,
      'last': summary.last,
      'fresh': summary.fresh,
      'due': summary.due,
      'ratings': summary.ratings,
      'favoriteRatings': summary.favoriteRatings,
      'next': summary.next?.millisecondsSinceEpoch,
      'futureDue': summary.futureDue,
      'nextDue': summary.due > 0 ? 0 : summary.next?.millisecondsSinceEpoch,
    });
  }
  final DateTime createdAt;

  bool get inbox => id == 'readcon-inbox';
  bool get archived => !inbox && !folder && settings['archived'] == true;
  int get newCount => archived
      ? 0
      : cards.where((card) => card.isNew && !card.suspended).length;
  int dueCount(DateTime now) => archived
      ? 0
      : cards.where((card) => !card.isNew && card.isDue(now)).length;

  Map<String, dynamic> _metadata() => {
    'parentId': parentId,
    'settings': settings,
    'type': type,
    'id': id,
    'name': name,
    'description': description,
    'frontTemplate': frontTemplate,
    'backTemplate': backTemplate,
    'createdAt': createdAt.millisecondsSinceEpoch,
  };

  Map<String, dynamic> toJson() => {
    ..._metadata(),
    'cards': cards.map((card) => card.toJson()).toList(),
  };

  factory FlashcardDeck.fromJson(Map<String, dynamic> json) => FlashcardDeck(
    parentId: json['parentId']?.toString(),
    settings: json['settings'] == null ? {} : Map<String, Object?>.from(json['settings'] as Map),
    type: json['type']?.toString() ?? 'basic',
    id: json['id']?.toString(),
    name: json['name']?.toString() ?? appMessages.untitledDeck,
    description: json['description']?.toString() ?? '',
    frontTemplate: json['frontTemplate']?.toString() ?? '{{Front}}',
    backTemplate:
        json['backTemplate']?.toString() ?? '{{FrontSide}}<hr>{{Back}}',
    cards: (json['cards'] as List? ?? [])
        .map((card) => BookFlashcard.fromJson(Map<String, dynamic>.from(card)))
        .toList(),
    createdAt: _dateFromJson(json['createdAt']) ?? DateTime.now(),
  );
}

const kMinAnnotationFont = 8.0, kMaxAnnotationFont = 144.0;

class InkStroke {
  InkStroke({
    required this.page,
    required this.points,
    this.color = 0xff202020,
    this.width = 3,
    this.widthFactors = const [],
  });
  final int page;
  final List<Offset> points;
  final int color;
  final double width;
  final List<double> widthFactors;
  Map<String, dynamic> toJson() => {
    'page': page,
    'color': color,
    'width': width,
    if (widthFactors.isNotEmpty) 'widthFactors': widthFactors,
    'points': points.map((p) => [p.dx, p.dy]).toList(),
  };
  factory InkStroke.fromJson(Map<String, dynamic> j) => InkStroke(
    page: j['page'],
    color: j['color'] ?? 0xff202020,
    width: (j['width'] as num?)?.toDouble() ?? 3,
    widthFactors:
        (j['widthFactors'] as List?)
            ?.map((value) => (value as num).toDouble())
            .toList() ??
        const [],
    points: (j['points'] as List)
        .map((p) => Offset((p[0] as num).toDouble(), (p[1] as num).toDouble()))
        .toList(),
  );
}

String verifiedAudioData(String payload, String expectedHash) {
  final data = jsonDecode(payload)['data'];
  if (data is! String ||
      sha256.convert(base64Decode(data)).toString() != expectedHash) {
    throw FormatException(appMessages.corruptAudio);
  }
  return data;
}

class BookAudioNote {
  BookAudioNote({
    required this.id,
    required this.page,
    required this.data,
    this.blobId,
    this.byteLength = 0,
    required this.durationMs,
    this.sequence,
    this.name = '',
    this.mimeType = 'audio/mp4',
  });

  final String id;
  final int page;
  String data;
  String? blobId;
  int byteLength;
  (String, String)? _inlineDigest;

  String inlineAudioHash() {
    final cached = _inlineDigest;
    if (cached != null && cached.$1 == data) return cached.$2;
    final hash = sha256.convert(base64Decode(data)).toString();
    _inlineDigest = (data, hash);
    return hash;
  }

  Future<Uint8List> bytes() async =>
      blobId == null ? base64Decode(data) : DocumentStorage.readAll(blobId!);
  Future<void> store() async {
    if (blobId != null || data.isEmpty) return;
    final id = 'audio-${DocumentStorage.createId()}';
    final decoded = base64Decode(data);
    await DocumentStorage.writeBytes(id, decoded);
    blobId = id;
    _inlineDigest = null;
    byteLength = decoded.length;
    data = '';
  }

  Future<Map<String, dynamic>> portable() async => toJson()
    ..remove('blobId')
    ..['data'] = base64Encode(await bytes());
  Future<void> release() async {
    final id = blobId;
    if (id == null || !id.startsWith('audio-doc-')) return;
    try {
      await DocumentStorage.delete(id);
    } catch (error) {
      debugPrint('Audio cleanup: $error');
    }
  }

  final int durationMs;
  final int? sequence;
  String name;
  final String mimeType;

  Map<String, dynamic> toJson() => {
    'id': id,
    'page': page,
    'data': data,
    if (blobId != null) 'blobId': blobId,
    if (byteLength > 0) 'byteLength': byteLength,
    'durationMs': durationMs,
    if (sequence != null) 'sequence': sequence,
    'name': name,
    'mimeType': mimeType,
  };

  factory BookAudioNote.fromJson(Map<String, dynamic> json) => BookAudioNote(
    id: (json['id'] ?? '').toString(),
    page: (json['page'] as num).toInt(),
    data: (json['data'] ?? '').toString(),
    blobId: json['blobId'] as String?,
    byteLength: (json['byteLength'] as num?)?.toInt() ?? 0,
    durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
    sequence: (json['sequence'] as num?)?.toInt(),
    name: (json['name'] ?? '').toString(),
    mimeType: (json['mimeType'] ?? 'audio/mp4').toString(),
  );
}

enum ReaderTool {
  ink,
  highlighter,
  eraser,
  lassoSelect,
  textSelect,
  eraserSelect,
  select,
  pan,
  line,
  arrow,
  polyLine,
  rectangle,
  ellipse,
  polygon,
  cloud,
  tape,
  laserPointer,
  text,
  callout,
  textHighlight,
  textUnderline,
  textSquiggly,
  textStrike,
  searchGoogle,
  searchChatGpt,
  note,
  pin,
  markupLibrary,
  image,
  imgFromCamera,
  hyperlink,
  audio,
  snapshot,
  bookmark,
  signature,
  stamp,
  calibration,
  length,
  perimeter,
  polyLength,
  area,
  volume,
  rectangleArea,
  redaction,
}

ReaderTool? readerToolFromName(String? name) {
  if (name == null) return null;
  for (final tool in ReaderTool.values) {
    if (tool.name == name) return tool;
  }
  return null;
}

extension ReaderToolDetails on ReaderTool {
  bool get isMarkupSelection =>
      this == ReaderTool.select || this == ReaderTool.lassoSelect;

  String localizedLabel(AppLocalizations strings) {
    return switch (this) {
      ReaderTool.ink => strings.toolPen,
      ReaderTool.highlighter => strings.toolFreeHighlighter,
      ReaderTool.eraser => strings.toolEraser,
      ReaderTool.lassoSelect => strings.toolLassoSelection,
      ReaderTool.textSelect => strings.toolSelectText,
      ReaderTool.eraserSelect => strings.toolEraser,
      ReaderTool.select => strings.toolSelectMarkup,
      ReaderTool.pan => strings.toolMovePage,
      ReaderTool.line => strings.toolLine,
      ReaderTool.arrow => strings.toolArrow,
      ReaderTool.polyLine => strings.toolPolyline,
      ReaderTool.rectangle => strings.toolRectangle,
      ReaderTool.ellipse => strings.toolEllipse,
      ReaderTool.polygon => strings.toolPolygon,
      ReaderTool.cloud => strings.toolCloud,
      ReaderTool.tape => strings.toolLinearMeasure,
      ReaderTool.laserPointer => strings.toolLaserPointer,
      ReaderTool.text => strings.toolInsertText,
      ReaderTool.callout => strings.toolCallout,
      ReaderTool.textHighlight => strings.toolHighlightText,
      ReaderTool.textUnderline => strings.toolUnderlineText,
      ReaderTool.textSquiggly => strings.toolWavyUnderline,
      ReaderTool.textStrike => strings.toolStrikethroughText,
      ReaderTool.searchGoogle => strings.toolSearchWithGoogle,
      ReaderTool.searchChatGpt => strings.toolSearchWithChatGpt,
      ReaderTool.note => strings.toolNote,
      ReaderTool.pin => strings.toolPin,
      ReaderTool.markupLibrary => strings.toolMarkupLibrary,
      ReaderTool.image || ReaderTool.imgFromCamera => strings.toolInsertImage,
      ReaderTool.hyperlink => strings.toolHyperlink,
      ReaderTool.audio => strings.toolAudioNote,
      ReaderTool.snapshot => strings.toolCapturePage,
      ReaderTool.bookmark => strings.toolBookmark,
      ReaderTool.signature => strings.toolSignature,
      ReaderTool.stamp => strings.toolStamp,
      ReaderTool.calibration => strings.toolCalibrateMeasurement,
      ReaderTool.length => strings.toolMeasureLength,
      ReaderTool.perimeter => strings.toolMeasurePerimeter,
      ReaderTool.polyLength => strings.toolMeasurePolyline,
      ReaderTool.area => strings.toolMeasureArea,
      ReaderTool.volume => strings.toolMeasureVolume,
      ReaderTool.rectangleArea => strings.toolMeasureRectangleArea,
      ReaderTool.redaction => strings.toolRedactSafely,
    };
  }

  IconData get icon => switch (this) {
    ReaderTool.ink => Icons.draw_outlined,
    ReaderTool.highlighter => Icons.brush_outlined,
    ReaderTool.lassoSelect => Icons.gesture,
    ReaderTool.textSelect => Icons.short_text,
    ReaderTool.eraser => Icons.auto_fix_normal_outlined,
    ReaderTool.eraserSelect =>
      const IconData(0xe001, fontFamily: 'ReadConTools'),
    ReaderTool.select => Icons.select_all,
    ReaderTool.pan => Icons.pan_tool_outlined,
    ReaderTool.line => Icons.horizontal_rule,
    ReaderTool.arrow => Icons.arrow_outward,
    ReaderTool.polyLine => Icons.polyline,
    ReaderTool.rectangle => Icons.crop_din,
    ReaderTool.ellipse => Icons.circle_outlined,
    ReaderTool.polygon => Icons.change_history,
    ReaderTool.cloud => Icons.cloud_outlined,
    ReaderTool.tape => Icons.timeline,
    ReaderTool.laserPointer => Icons.flare,
    ReaderTool.text => Icons.text_fields,
    ReaderTool.callout => Icons.chat_bubble_outline,
    ReaderTool.textHighlight => Icons.highlight,
    ReaderTool.textUnderline => Icons.format_underlined,
    ReaderTool.textSquiggly => Icons.waves,
    ReaderTool.textStrike => Icons.format_strikethrough,
    ReaderTool.searchGoogle => Icons.search,
    ReaderTool.searchChatGpt => Icons.smart_toy_outlined,
    ReaderTool.note => Icons.sticky_note_2_outlined,
    ReaderTool.pin => Icons.push_pin_outlined,
    ReaderTool.markupLibrary => Icons.library_books_outlined,
    ReaderTool.image => Icons.image_outlined,
    ReaderTool.imgFromCamera => Icons.add_a_photo_outlined,
    ReaderTool.hyperlink => Icons.link,
    ReaderTool.audio => Icons.mic_none,
    ReaderTool.snapshot => Icons.photo_camera_outlined,
    ReaderTool.bookmark => Icons.bookmark_border,
    ReaderTool.signature => Icons.draw,
    ReaderTool.stamp => Icons.approval_outlined,
    ReaderTool.calibration => Icons.straighten,
    ReaderTool.length => Icons.square_foot,
    ReaderTool.perimeter => Icons.crop_free,
    ReaderTool.polyLength => Icons.route,
    ReaderTool.area => Icons.grid_on,
    ReaderTool.volume => Icons.view_in_ar,
    ReaderTool.rectangleArea => Icons.area_chart,
    ReaderTool.redaction => Icons.visibility_off_outlined,
  };
}

class Book {
  Book({
    required this.name,
    required this.ext,
    required this.storageId,
    String? readingId,
    this.pdfOutputStorageId,
    this.pdfOutputDirty = false,
    this.favorite = false,
    this.collection = '',
    this.folderPath = '',
    this.progress = 0,
    this.currentPage,
    this.textOffset,
    this.note = '',
    List<BookHighlight>? highlights,
    List<BookFlashcard>? flashcards,
    List<InkStroke>? inkStrokes,
    List<BookMarkup>? markups,
    List<int>? bookmarks,
    Map<String, dynamic>? readingOptions,
    this.drawingLayout,
    Map<int, String>? calibrationUnits,
    Map<int, int>? bookmarkOffsets,
    Map<int, double>? calibrationScales,
    List<BookImage>? images,
    List<BookTextAnnotation>? textAnnotations,
    List<BookAudioNote>? audioNotes,
  }) : readingId = readingId ?? storageId,
       highlights = highlights ?? [],
       flashcards = flashcards ?? [],
       inkStrokes = inkStrokes ?? [],
       markups = markups ?? [],
       readingOptions = readingOptions ?? {},
       bookmarks = bookmarks ?? [],
       calibrationUnits = calibrationUnits ?? {},
       bookmarkOffsets = bookmarkOffsets ?? {},
       calibrationScales = calibrationScales ?? {},
       images = images ?? [],
       textAnnotations = textAnnotations ?? [],
       audioNotes = audioNotes ?? [];

  String name, ext, storageId, note, collection, folderPath;
  // File storage IDs can change during a restore.
  final String readingId;
  String get encodedPosition => jsonEncode([
    currentPage, if (textOffset != null) textOffset, progress,
  ]);
  String? pdfOutputStorageId;
  bool pdfOutputDirty;
  bool favorite;
  int pdfEditGeneration = 0;
  double progress;
  int? currentPage, textOffset;

  // An invalid incremental position must never hide the underlying book.
  bool restorePosition(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is! List || (data.length != 2 && data.length != 3)) return false;
      final page = data.first;
      final offset = data.length == 3 ? data[1] : null;
      final fraction = data.last;
      if (page != null && (page is! int || page < 1)) return false;
      if (offset != null && (offset is! int || offset < 0)) return false;
      if (fraction is! num || !fraction.isFinite || fraction < 0 || fraction > 1) {
        return false;
      }
      currentPage = page as int?;
      textOffset = offset as int?;
      progress = fraction.toDouble();
      return true;
    } on FormatException {
      return false;
    }
  }

  final List<BookHighlight> highlights;
  final List<BookFlashcard> flashcards;
  final List<InkStroke> inkStrokes;
  final List<BookMarkup> markups;
  final Map<String, dynamic> readingOptions;
  final List<int> bookmarks;
  Map<String, dynamic>? drawingLayout;
  static Map<String, dynamic>? _parseLayout(dynamic data) {
    if (data is! Map ||
        data['horizontal'] is! bool ||
        data['family'] is! String) {
      return null;
    }
    for (final key in ['w', 'h', 'font', 'scale', 'spacing']) {
      final v = data[key];
      if (v is! num || !v.isFinite || v <= 0 || v > 16384) return null;
    }
    return Map<String, dynamic>.from(data);
  }

  final Map<int, String> calibrationUnits;
  final Map<int, int> bookmarkOffsets;
  final Map<int, double> calibrationScales;
  final List<BookImage> images;
  final List<BookTextAnnotation> textAnnotations;
  final List<BookAudioNote> audioNotes;

  Map<String, dynamic> toJson({bool includeAudioNotes = true, bool includeLayers = true}) => {
    'name': name,
    'ext': ext,
    'storageId': storageId,
    'readingId': readingId,
    if (collection.isNotEmpty) 'collection': collection,
    if (folderPath.isNotEmpty) 'folderPath': folderPath,
    'pdfOutputStorageId': pdfOutputStorageId,
    if (pdfOutputDirty) 'pdfOutputDirty': true,
    if (favorite) 'favorite': true,
    'progress': progress,
    'currentPage': currentPage,
    if (textOffset != null) 'textOffset': textOffset,
    'note': note,
    if (includeLayers) 'highlights': highlights.map((h) => h.toJson()).toList(),
    'flashcards': flashcards.map((c) => c.toJson()).toList(),
    if (includeLayers) 'inkStrokes': inkStrokes.map((s) => s.toJson()).toList(),
    if (includeLayers) 'markups': markups.map((markup) => markup.toJson()).toList(),
    if (calibrationUnits.isNotEmpty)
      'calibrationUnits': calibrationUnits.map(
        (k, v) => MapEntry(k.toString(), v),
      ),
    if (bookmarkOffsets.isNotEmpty)
      'bookmarkOffsets': bookmarkOffsets.map(
        (k, v) => MapEntry(k.toString(), v),
      ),
    if (drawingLayout != null &&
        (!includeLayers || inkStrokes.isNotEmpty ||
            markups.isNotEmpty ||
            textAnnotations.isNotEmpty))
      'drawingLayout': drawingLayout,
    if (readingOptions.isNotEmpty) 'readingOptions': readingOptions,
    'bookmarks': bookmarks,
    'calibrationScales': calibrationScales.map(
      (page, scale) => MapEntry(page.toString(), scale),
    ),
    if (includeLayers) 'images': images.map((e) => e.toJson()).toList(),
    if (includeLayers) 'textAnnotations': textAnnotations.map((e) => e.toJson()).toList(),
    if (includeAudioNotes)
      'audioNotes': audioNotes.map((e) => e.toJson()).toList(),
  };

  factory Book.fromJson(Map<String, dynamic> j) => Book(
    name: j['name'],
    ext: j['ext'],
    storageId: j['storageId'],
    readingId: j['readingId'] as String?,
    collection: j['collection']?.toString() ?? '',
    folderPath: ReadingFolders.normalize(j['folderPath']),
    pdfOutputStorageId: j['pdfOutputStorageId'],
    pdfOutputDirty: j['pdfOutputDirty'] == true,
    favorite: j['favorite'] == true,
    images: (j['images'] as List?)
        ?.map((e) => BookImage.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    textAnnotations: (j['textAnnotations'] as List?)
        ?.map((e) => BookTextAnnotation.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    audioNotes: (j['audioNotes'] as List?)
        ?.map((e) => BookAudioNote.fromJson(Map<String, dynamic>.from(e)))
        .toList(),
    progress: (j['progress'] as num?)?.toDouble() ?? 0,
    textOffset: (j['textOffset'] as num?)?.toInt(),
    currentPage: (j['currentPage'] as num?)?.toInt(),
    note: j['note'] as String? ?? '',
    highlights: (j['highlights'] as List?)
        ?.map((h) => BookHighlight.fromJson(Map<String, dynamic>.from(h)))
        .toList(),
    flashcards: (j['flashcards'] as List?)
        ?.map((c) => BookFlashcard.fromJson(Map<String, dynamic>.from(c)))
        .toList(),
    inkStrokes: (j['inkStrokes'] as List?)
        ?.map((s) => InkStroke.fromJson(Map<String, dynamic>.from(s)))
        .toList(),
    markups: (j['markups'] as List?)
        ?.map(
          (markup) => BookMarkup.fromJson(Map<String, dynamic>.from(markup)),
        )
        .toList(),
    calibrationUnits: (j['calibrationUnits'] as Map?)?.map(
      (k, v) => MapEntry(int.parse(k.toString()), v as String),
    ),
    bookmarkOffsets: (j['bookmarkOffsets'] as Map?)?.map(
      (k, v) => MapEntry(int.parse(k.toString()), v as int),
    ),
    readingOptions: j['readingOptions'] is Map
        ? Map<String, dynamic>.from(j['readingOptions']) : null,
    drawingLayout: _parseLayout(j['drawingLayout']),
    bookmarks: (j['bookmarks'] as List?)
        ?.map((page) => (page as num).toInt())
        .toList(),
    calibrationScales: (j['calibrationScales'] as Map?)?.map(
      (page, scale) =>
          MapEntry(int.parse(page.toString()), (scale as num).toDouble()),
    ),
  );
}
