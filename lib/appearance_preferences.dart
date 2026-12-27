part of 'main.dart';

enum ReaderBackground { paper, sepia, mint, blue, night }

enum ReaderPageFlow { automatic, vertical, horizontal }

extension ReaderBackgroundStyle on ReaderBackground {
  Color get color => switch (this) {
    ReaderBackground.paper => const Color(0xfff8f8f5),
    ReaderBackground.sepia => const Color(0xfff1e7d1),
    ReaderBackground.mint => const Color(0xffe6f1e8),
    ReaderBackground.blue => const Color(0xffe8f0fa),
    ReaderBackground.night => const Color(0xff17191d),
  };

  ColorFilter get pdfFilter {
    final base = this == ReaderBackground.night ? foreground : Colors.black;
    final target = color;
    return ColorFilter.matrix([
      target.r - base.r,
      0,
      0,
      0,
      base.r * 255,
      0,
      target.g - base.g,
      0,
      0,
      base.g * 255,
      0,
      0,
      target.b - base.b,
      0,
      base.b * 255,
      0,
      0,
      0,
      1,
      0,
    ]);
  }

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

const stylusButtonToolNames = <String>{
  'ink',
  'highlighter',
  'eraserSelect',
  'line',
  'arrow',
  'polyLine',
  'rectangle',
  'ellipse',
  'polygon',
  'cloud',
  'tape',
  'length',
  'perimeter',
  'polyLength',
  'area',
  'rectangleArea',
};

Future<void> _ignoreAppearancePreferenceChange(AppPreferences _) async {}

AppLocalizations _appStrings(BuildContext context) =>
    AppLocalizations.of(context) ?? lookupAppLocalizations(const Locale('pt'));

class AppPreferences {
  const AppPreferences({
    this.themeMode = ThemeMode.system,
    this.showGemini = true,
    this.geminiAccount = '',
    this.pureBlack = false,
    this.languageCode = 'pt',
    this.readerFontFamily = 'system',
    this.readerFontSize = 19,
    this.readerLineSpacing = 1.75,
    this.readerBackground = ReaderBackground.paper,
    this.accentColor = 0xff185d9b,
    this.readerMarkupColor = 0xff185d9b,
    this.readerMarkupWidth = 3,
    this.readerEraserRadius = 12,
    this.readerMarkerWidth = 18,
    this.readerTwoPages = false,
    this.readerPageFlow = ReaderPageFlow.automatic,
    this.stylusButtonTool = 'eraserSelect',
    this.favoriteReaderTools = defaultFavoriteReaderTools,
  });

  final ThemeMode themeMode;
  static bool get geminiAvailable => false;
  bool get geminiVisible => geminiAvailable && showGemini;

  final bool showGemini;
  final String geminiAccount;
  final bool pureBlack;
  final String languageCode;
  final String readerFontFamily;
  final double readerFontSize;
  final double readerLineSpacing;
  final ReaderBackground readerBackground;
  final int accentColor;
  final int readerMarkupColor;
  final double readerMarkupWidth;
  final double readerEraserRadius;
  final double readerMarkerWidth;
  final bool readerTwoPages;
  final ReaderPageFlow readerPageFlow;
  final String stylusButtonTool;
  final List<String> favoriteReaderTools;

  AppPreferences copyWith({
    ThemeMode? themeMode,
    bool? showGemini,
    String? geminiAccount,
    bool? pureBlack,
    String? languageCode,
    String? readerFontFamily,
    double? readerFontSize,
    double? readerLineSpacing,
    ReaderBackground? readerBackground,
    int? accentColor,
    int? readerMarkupColor,
    double? readerMarkupWidth,
    double? readerEraserRadius,
    double? readerMarkerWidth,
    bool? readerTwoPages,
    ReaderPageFlow? readerPageFlow,
    String? stylusButtonTool,
    List<String>? favoriteReaderTools,
  }) => AppPreferences(
    themeMode: themeMode ?? this.themeMode,
    showGemini: showGemini ?? this.showGemini,
    geminiAccount: geminiAccount ?? this.geminiAccount,
    pureBlack: pureBlack ?? this.pureBlack,
    languageCode: languageCode ?? this.languageCode,
    readerFontFamily: readerFontFamily ?? this.readerFontFamily,
    readerFontSize: readerFontSize ?? this.readerFontSize,
    readerLineSpacing: readerLineSpacing ?? this.readerLineSpacing,
    readerBackground: readerBackground ?? this.readerBackground,
    accentColor: accentColor ?? this.accentColor,
    readerMarkupColor: readerMarkupColor ?? this.readerMarkupColor,
    readerMarkupWidth: readerMarkupWidth ?? this.readerMarkupWidth,
    readerEraserRadius: readerEraserRadius ?? this.readerEraserRadius,
    readerMarkerWidth: readerMarkerWidth ?? this.readerMarkerWidth,
    readerTwoPages: readerTwoPages ?? this.readerTwoPages,
    readerPageFlow: readerPageFlow ?? this.readerPageFlow,
    stylusButtonTool: stylusButtonTool ?? this.stylusButtonTool,
    favoriteReaderTools: List.unmodifiable(
      favoriteReaderTools ?? this.favoriteReaderTools,
    ),
  );

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.name,
    'showGemini': showGemini,
    if (geminiAccount.isNotEmpty) 'geminiAccount': geminiAccount,
    'pureBlack': pureBlack,
    'languageCode': languageCode,
    'readerFontFamily': readerFontFamily,
    'readerFontSize': readerFontSize,
    'readerLineSpacing': readerLineSpacing,
    'readerBackground': readerBackground.name,
    'accentColor': accentColor,
    'readerMarkupColor': readerMarkupColor,
    'readerMarkupWidth': readerMarkupWidth,
    'readerEraserRadius': readerEraserRadius,
    'readerMarkerWidth': readerMarkerWidth,
    'readerTwoPages': readerTwoPages,
    'readerPageFlow': readerPageFlow.name,
    'stylusButtonTool': stylusButtonTool,
    'favoriteReaderTools': favoriteReaderTools,
  };

  factory AppPreferences.fromJson(Map<String, dynamic> json) {
    num? number(String key) {
      final value = json[key];
      return value is num && value.isFinite ? value : null;
    }

    final themeMode = ThemeMode.values
        .where((mode) => mode.name == json['themeMode'])
        .firstOrNull;
    final background = ReaderBackground.values
        .where((value) => value.name == json['readerBackground'])
        .firstOrNull;
    final pageFlow = ReaderPageFlow.values
        .where((value) => value.name == json['readerPageFlow'])
        .firstOrNull;
    const fontFamilies = {'system', 'serif', 'sans-serif', 'monospace'};
    final requestedFont = json['readerFontFamily']?.toString() ?? 'system';
    final requestedLanguage = json['languageCode']?.toString() ?? 'pt';
    final requestedStylusTool =
        json['stylusButtonTool']?.toString() ?? ReaderTool.eraserSelect.name;
    final savedTools = json['favoriteReaderTools'];
    final favoriteTools = (savedTools is List ? savedTools : defaultFavoriteReaderTools)
        .whereType<String>()
        .map((name) => name == ReaderTool.eraser.name
            ? ReaderTool.eraserSelect.name
            : name)
        .where((name) => name != ReaderTool.signature.name)
        .where((name) => ReaderTool.values.any((tool) => tool.name == name))
        .toSet()
        .toList();

    return AppPreferences(
      themeMode: themeMode ?? ThemeMode.system,
      showGemini: json['showGemini'] != false,
      geminiAccount: json['geminiAccount'] is String &&
              RegExp(r'^[a-zA-Z0-9_-]{1,255}$').hasMatch(json['geminiAccount'] as String)
          ? json['geminiAccount'] as String
          : '',
      pureBlack: json['pureBlack'] == true,
      languageCode:
          RegExp(r'^(system|[a-z]{2}(-[A-Z]{2})?)$').hasMatch(requestedLanguage)
          ? requestedLanguage
          : 'pt',
      readerFontFamily: fontFamilies.contains(requestedFont)
          ? requestedFont
          : 'system',
      readerFontSize: (number('readerFontSize')?.toDouble() ?? 19)
          .clamp(14, 34)
          .toDouble(),
      readerLineSpacing:
          (number('readerLineSpacing')?.toDouble() ?? 1.75)
              .clamp(1.2, 2.4)
              .toDouble(),
      readerBackground: background ?? ReaderBackground.paper,
      accentColor: number('accentColor')?.toInt() ?? 0xff185d9b,
      readerMarkupColor:
          number('readerMarkupColor')?.toInt() ?? 0xff185d9b,
      readerMarkupWidth: (number('readerMarkupWidth')?.toDouble() ?? 3)
          .clamp(1, 40)
          .toDouble(),
      readerMarkerWidth: (number('readerMarkerWidth')?.toDouble() ?? 18)
          .clamp(8, 40).toDouble(),
      readerEraserRadius: (number('readerEraserRadius')?.toDouble() ?? 12)
          .clamp(6, 24).toDouble(),
      readerTwoPages: json['readerTwoPages'] == true,
      readerPageFlow: pageFlow ?? ReaderPageFlow.automatic,
      stylusButtonTool: stylusButtonToolNames.contains(requestedStylusTool)
          ? requestedStylusTool
          : 'eraserSelect',
      favoriteReaderTools: favoriteTools,
    );
  }
}
