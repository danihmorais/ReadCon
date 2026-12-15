part of 'main.dart';

enum ReaderBackground { paper, sepia, mint, blue, night }

extension ReaderBackgroundStyle on ReaderBackground {
  String get label => switch (this) {
    ReaderBackground.paper => 'Papel claro',
    ReaderBackground.sepia => 'Sépia',
    ReaderBackground.mint => 'Verde suave',
    ReaderBackground.blue => 'Azul suave',
    ReaderBackground.night => 'Noturno',
  };

  Color get color => switch (this) {
    ReaderBackground.paper => const Color(0xfff8f8f5),
    ReaderBackground.sepia => const Color(0xfff1e7d1),
    ReaderBackground.mint => const Color(0xffe6f1e8),
    ReaderBackground.blue => const Color(0xffe8f0fa),
    ReaderBackground.night => const Color(0xff17191d),
  };

  Color get foreground => this == ReaderBackground.night
      ? const Color(0xffe7e9ed)
      : const Color(0xff202124);
}

const defaultFavoriteReaderTools = [
  'ink',
  'highlighter',
  'textHighlight',
  'note',
  'select',
];

Future<void> _ignoreAppearancePreferenceChange(AppPreferences _) async {}

AppLocalizations _appStrings(BuildContext context) =>
    AppLocalizations.of(context) ?? lookupAppLocalizations(const Locale('pt'));

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.languageCode = 'pt',
    this.readerFontFamily = 'system',
    this.readerFontSize = 19,
    this.readerLineSpacing = 1.75,
    this.readerBackground = ReaderBackground.paper,
    this.accentColor = 0xff185d9b,
    this.favoriteReaderTools = defaultFavoriteReaderTools,
  });

  final ThemeMode themeMode;
  final String languageCode;
  final String readerFontFamily;
  final double readerFontSize;
  final double readerLineSpacing;
  final ReaderBackground readerBackground;
  final int accentColor;
  final List<String> favoriteReaderTools;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    String? languageCode,
    String? readerFontFamily,
    double? readerFontSize,
    double? readerLineSpacing,
    ReaderBackground? readerBackground,
    int? accentColor,
    List<String>? favoriteReaderTools,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    languageCode: languageCode ?? this.languageCode,
    readerFontFamily: readerFontFamily ?? this.readerFontFamily,
    readerFontSize: readerFontSize ?? this.readerFontSize,
    readerLineSpacing: readerLineSpacing ?? this.readerLineSpacing,
    readerBackground: readerBackground ?? this.readerBackground,
    accentColor: accentColor ?? this.accentColor,
    favoriteReaderTools: List.unmodifiable(
      favoriteReaderTools ?? this.favoriteReaderTools,
    ),
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'languageCode': languageCode,
    'readerFontFamily': readerFontFamily,
    'readerFontSize': readerFontSize,
    'readerLineSpacing': readerLineSpacing,
    'readerBackground': readerBackground.name,
    'accentColor': accentColor,
    'favoriteReaderTools': favoriteReaderTools,
  };

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    final themeMode = ThemeMode.values
        .where((mode) => mode.name == json['themeMode'])
        .firstOrNull;
    final background = ReaderBackground.values
        .where((value) => value.name == json['readerBackground'])
        .firstOrNull;
    const fontFamilies = {'system', 'serif', 'sans-serif', 'monospace'};
    final requestedFont = json['readerFontFamily']?.toString() ?? 'system';
    final requestedLanguage = json['languageCode']?.toString() ?? 'pt';
    final hasFavoriteTools = json['favoriteReaderTools'] is List;
    final favoriteTools = (json['favoriteReaderTools'] as List? ?? [])
        .map((tool) => tool.toString())
        .where((name) => ReaderTool.values.any((tool) => tool.name == name))
        .toSet()
        .toList();

    return AppPreferences(
      themeMode: themeMode ?? ThemeMode.system,
      languageCode:
          RegExp(r'^(system|[a-z]{2}(-[A-Z]{2})?)$').hasMatch(requestedLanguage)
          ? requestedLanguage
          : 'pt',
      readerFontFamily: fontFamilies.contains(requestedFont)
          ? requestedFont
          : 'system',
      readerFontSize: ((json['readerFontSize'] as num?)?.toDouble() ?? 19)
          .clamp(14, 34)
          .toDouble(),
      readerLineSpacing:
          ((json['readerLineSpacing'] as num?)?.toDouble() ?? 1.75)
              .clamp(1.2, 2.4)
              .toDouble(),
      readerBackground: background ?? ReaderBackground.paper,
      accentColor: (json['accentColor'] as num?)?.toInt() ?? 0xff185d9b,
      favoriteReaderTools: hasFavoriteTools
          ? favoriteTools
          : defaultFavoriteReaderTools,
    );
  }
}

extension ReaderToolLocalization on ReaderTool {
  String localizedLabel(AppLocalizations strings) {
    if (strings.localeName != 'en') return label;
    return switch (this) {
      ReaderTool.ink => 'Pen',
      ReaderTool.highlighter => 'Freehand highlighter',
      ReaderTool.eraser => 'Eraser',
      ReaderTool.lassoSelect => 'Lasso select',
      ReaderTool.textSelect => 'Text select',
      ReaderTool.eraserSelect => 'Erase selection',
      ReaderTool.select => 'Select markup',
      ReaderTool.pan => 'Pan page',
      ReaderTool.line => 'Line',
      ReaderTool.arrow => 'Arrow',
      ReaderTool.polyLine => 'Polyline',
      ReaderTool.rectangle => 'Rectangle',
      ReaderTool.ellipse => 'Ellipse',
      ReaderTool.polygon => 'Polygon',
      ReaderTool.cloud => 'Cloud',
      ReaderTool.tape => 'Length measure',
      ReaderTool.laserPointer => 'Laser pointer',
      ReaderTool.text => 'Insert text',
      ReaderTool.callout => 'Callout',
      ReaderTool.textHighlight => 'Text highlight',
      ReaderTool.textUnderline => 'Underline text',
      ReaderTool.textSquiggly => 'Wavy underline',
      ReaderTool.textStrike => 'Strikethrough',
      ReaderTool.textCleaner => 'Clear text markups',
      ReaderTool.note => 'Note',
      ReaderTool.pin => 'Pin',
      ReaderTool.markupLibrary => 'Markup library',
      ReaderTool.image => 'Insert image',
      ReaderTool.imgFromCamera => 'Insert image',
      ReaderTool.hyperlink => 'Hyperlink',
      ReaderTool.audio => 'Audio note',
      ReaderTool.snapshot => 'Capture page',
      ReaderTool.bookmark => 'Bookmark',
      ReaderTool.signature => 'Signature',
      ReaderTool.stamp => 'Stamp',
      ReaderTool.calibration => 'Calibrate',
      ReaderTool.length => 'Measure length',
      ReaderTool.perimeter => 'Measure perimeter',
      ReaderTool.polyLength => 'Measure polyline',
      ReaderTool.area => 'Measure area',
      ReaderTool.volume => 'Measure volume',
      ReaderTool.rectangleArea => 'Measure rectangle area',
      ReaderTool.redaction => 'Secure redaction',
    };
  }
}
