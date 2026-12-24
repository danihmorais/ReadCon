part of 'main.dart';

Color _inkFor(Color background) =>
    background.computeLuminance() > 0.179 ? Colors.black : Colors.white;
String _swatchName(int value, AppLocalizations s) => switch (value) {
  0xff185d9b => s.swatchBlue,
  0xff202020 => s.swatchBlack,
  0xffc62828 => s.swatchRed,
  0xff2e7d32 => s.swatchGreen,
  0xff6a1b9a => s.swatchPurple,
  0xffff9800 => s.swatchOrange,
  0xffffeb3b => s.swatchYellow,
  0xff087f8c => s.swatchTeal,
  0xff6750a4 => s.swatchViolet,
  0xffad1457 => s.swatchPink,
  0xff526168 => s.slateSwatch,
  0xff287342 => s.swatchGreen,
  0xff41478c => s.indigoSwatch,
  _ => s.swatchRust,
};

class AppearanceSettingsSheet extends StatefulWidget {
  const AppearanceSettingsSheet({
    super.key,
    required this.preferences,
    required this.onChanged,
  });

  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onChanged;

  @override
  State<AppearanceSettingsSheet> createState() =>
      _AppearanceSettingsSheetState();
}

class _AppearanceSettingsSheetState extends State<AppearanceSettingsSheet> {
  late AppPreferences preferences = widget.preferences;
  bool saving = false;
  final Map<String, double> sliderPreviews = {};

  Future<void> _update(AppPreferences value) async {
    final previous = preferences;
    setState(() {
      preferences = value;
      saving = true;
    });
    try {
      await widget.onChanged(value);
    } catch (error) {
      if (mounted) {
        setState(() => preferences = previous);
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              _appStrings(context).appearanceSaveError(errorText(error)),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _addFavoriteTool() async {
    final language = _appStrings(context);
    final available = ReaderTool.values
        .where(
          (tool) =>
              tool != ReaderTool.text &&
              tool != ReaderTool.eraser &&
              tool != ReaderTool.imgFromCamera &&
              tool != ReaderTool.signature,
        )
        .where((tool) => !preferences.favoriteReaderTools.contains(tool.name))
        .toList();
    if (available.isEmpty) return;
    final tool = await showModalBottomSheet<ReaderTool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(title: Text(language.addFavoriteTool)),
            ...available.map(
              (tool) => ListTile(
                leading: Icon(tool.icon),
                title: Text(tool.localizedLabel(language)),
                onTap: () => Navigator.pop(sheetContext, tool),
              ),
            ),
          ],
        ),
      ),
    );
    if (tool == null) return;
    await _update(
      preferences.copyWith(
        favoriteReaderTools: [...preferences.favoriteReaderTools, tool.name],
      ),
    );
  }

  Future<void> _reorderTools(int oldIndex, int newIndex) async {
    final tools = [...preferences.favoriteReaderTools];
    final tool = tools.removeAt(oldIndex);
    tools.insert(newIndex, tool);
    await _update(preferences.copyWith(favoriteReaderTools: tools));
  }

  @override
  Widget build(BuildContext context) {
    final strings = _appStrings(context);
    final heading = Theme.of(context).textTheme.titleMedium
        ?.copyWith(color: Theme.of(context).colorScheme.primary);
    final stylusTools = ReaderTool.values
        .where((tool) => stylusButtonToolNames.contains(tool.name))
        .toList();
    const accentColors = <int>[
      0xff185d9b,
      0xff087f8c,
      0xff6750a4,
      0xffad1457,
      0xffb44e0c,
      0xff526168,
      0xff287342,
      0xff41478c,
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .9,
        child: Column(
          children: [
            AppBar(
              title: Text(
                strings.appearanceSettings,
                maxLines: 2,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              automaticallyImplyLeading: false,
              actions: [
                if (saving)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(
                    strings.uiThemeColorsAndLanguage,
                    style: heading,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<ThemeMode>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    initialValue: preferences.themeMode,
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text(strings.followSystem),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text(strings.lightTheme),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text(strings.darkTheme),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              _update(preferences.copyWith(themeMode: value));
                            }
                          },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.pureBlack),
                    value: preferences.pureBlack,
                    onChanged:
                        saving || preferences.themeMode == ThemeMode.light
                        ? null
                        : (value) => _update(
                            preferences.copyWith(pureBlack: value),
                          ),
                  ),
                  Text(strings.accentColor, style: heading),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final value in accentColors)
                        Semantics(
                          selected: preferences.accentColor == value,
                          child: IconButton(
                            tooltip: _swatchName(value, strings),
                            onPressed: saving
                                ? null
                                : () => _update(
                                    preferences.copyWith(accentColor: value),
                                  ),
                            icon: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  width: 2,
                                  color: preferences.accentColor == value
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Colors.transparent,
                                ),
                              ),
                              child: CircleAvatar(
                                backgroundColor: Color(value),
                                child: preferences.accentColor == value
                                    ? Icon(
                                        Icons.check,
                                        color: _inkFor(Color(value)),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(strings.previewLabel, style: heading),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.style_outlined, color: Color(preferences.accentColor)),
                            title: Text(strings.flashcardLibraryTitle),
                            subtitle: Text(strings.deckCardCount(3)),
                          ),
                          Card(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(strings.questionLabel, style: Theme.of(context).textTheme.labelMedium),
                                  Text(strings.readingSample),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: preferences.readerBackground.color,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Text(
                      strings.readingSample,
                      style: TextStyle(
                        fontFamily: preferences.readerFontFamily == 'system'
                            ? null
                            : preferences.readerFontFamily,
                        fontSize:
                            sliderPreviews['readerFontSize'] ??
                            preferences.readerFontSize,
                        height:
                            sliderPreviews['readerLineSpacing'] ??
                            preferences.readerLineSpacing,
                        color: preferences.readerBackground.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.fontFamily,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  ButtonTheme(
                    alignedDropdown: true,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      initialValue: preferences.readerFontFamily,
                      items: [
                        DropdownMenuItem(
                          value: 'system',
                          child: Text(strings.systemFont),
                        ),
                        DropdownMenuItem(
                          value: 'serif',
                          child: Text(strings.serifFont),
                        ),
                        DropdownMenuItem(
                          value: 'sans-serif',
                          child: Text(strings.sansSerifFont),
                        ),
                        DropdownMenuItem(
                          value: 'monospace',
                          child: Text(strings.monospaceFont),
                        ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value != null) {
                                _update(
                                  preferences.copyWith(readerFontFamily: value),
                                );
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.readerPageFlow,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  ButtonTheme(
                    alignedDropdown: true,
                    child: DropdownButtonFormField<ReaderPageFlow>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      initialValue: preferences.readerPageFlow,
                      items: [
                        DropdownMenuItem(
                          value: ReaderPageFlow.automatic,
                          child: Text(strings.readerPageFlowAutomatic),
                        ),
                        DropdownMenuItem(
                          value: ReaderPageFlow.vertical,
                          child: Text(strings.readerPageFlowVertical),
                        ),
                        DropdownMenuItem(
                          value: ReaderPageFlow.horizontal,
                          child: Text(strings.readerPageFlowHorizontal),
                        ),
                      ],
                      onChanged: saving
                          ? null
                          : (value) {
                              if (value != null) {
                                _update(
                                  preferences.copyWith(readerPageFlow: value),
                                );
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  _slider(
                    context,
                    key: 'readerFontSize',
                    label: strings.fontSize,
                    value: preferences.readerFontSize,
                    minimum: 14,
                    maximum: 34,
                    divisions: 20,
                    updatePreferences: (value) =>
                        preferences.copyWith(readerFontSize: value),
                  ),
                  _slider(
                    context,
                    key: 'readerLineSpacing',
                    label: strings.lineSpacing,
                    value: preferences.readerLineSpacing,
                    minimum: 1.2,
                    maximum: 2.4,
                    divisions: 12,
                    updatePreferences: (value) =>
                        preferences.copyWith(readerLineSpacing: value),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.pageBackground,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 8,
                    children: ReaderBackground.values.map((background) {
                      final selected =
                          preferences.readerBackground == background;
                      return ChoiceChip(
                        label: Text(_backgroundLabel(strings, background)),
                        selected: selected,
                        avatar: CircleAvatar(
                          backgroundColor: background.color,
                          radius: 8,
                        ),
                        onSelected: saving
                            ? null
                            : (_) => _update(
                                preferences.copyWith(
                                  readerBackground: background,
                                ),
                              ),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 24),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    leading: const Icon(Icons.draw_outlined),
                    title: Text(strings.markupTools),
                    subtitle: Text(
                      _appStrings(context).uiShortcutsAndPenButton,
                    ),
                    children: [
                      Text(strings.stylusButtonTool),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        initialValue: preferences.stylusButtonTool,
                        items: stylusTools
                            .map(
                              (tool) => DropdownMenuItem(
                                value: tool.name,
                                child: Text(tool.localizedLabel(strings)),
                              ),
                            )
                            .toList(),
                        onChanged: saving
                            ? null
                            : (value) {
                                if (value != null) {
                                  _update(
                                    preferences.copyWith(
                                      stylusButtonTool: value,
                                    ),
                                  );
                                }
                              },
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(strings.favoriteTools, style: heading),
                          ),
                          IconButton(
                            tooltip: strings.addFavoriteTool,
                            onPressed: saving ? null : _addFavoriteTool,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      Text(strings.favoriteToolsHint),
                      const SizedBox(height: 8),
                      if (preferences.favoriteReaderTools.isEmpty)
                        Text(strings.noFavoriteTools)
                      else
                        ReorderableListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          buildDefaultDragHandles: false,
                          itemCount: preferences.favoriteReaderTools.length,
                          onReorderItem: saving ? (_, _) {} : _reorderTools,
                          itemBuilder: (context, index) {
                            final name = preferences.favoriteReaderTools[index];
                            final tool = ReaderTool.values
                                .where((value) => value.name == name)
                                .firstOrNull;
                            if (tool == null ||
                                tool == ReaderTool.text ||
                                tool == ReaderTool.eraser ||
                                tool == ReaderTool.signature) {
                              return const SizedBox.shrink();
                            }
                            return ListTile(
                              key: ValueKey(name),
                              leading: ReorderableDragStartListener(
                                index: index,
                                enabled: !saving,
                                child: const SizedBox.square(
                                  dimension: 44,
                                  child: Icon(Icons.drag_handle),
                                ),
                              ),
                              title: Text(tool.localizedLabel(strings)),
                              trailing: IconButton(
                                tooltip: strings.removeFavoriteTool,
                                onPressed: saving
                                    ? null
                                    : () {
                                        final tools = [
                                          ...preferences.favoriteReaderTools,
                                        ]..remove(name);
                                        _update(
                                          preferences.copyWith(
                                            favoriteReaderTools: tools,
                                          ),
                                        );
                                      },
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  Text(strings.interfaceLanguage, style: heading),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    initialValue: preferences.languageCode,
                    items: [
                      DropdownMenuItem(value: 'system', child: Text(strings.systemLanguage)),
                      DropdownMenuItem(value: 'pt', child: Text(strings.portuguese)),
                      DropdownMenuItem(value: 'en', child: Text(strings.english)),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              _update(preferences.copyWith(languageCode: value));
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  if (kIsWeb) const _DeviceSettings(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider(
    BuildContext context, {
    required String key,
    required String label,
    required double value,
    required double minimum,
    required double maximum,
    required int divisions,
    required AppPreferences Function(double) updatePreferences,
  }) {
    final displayedValue = sliderPreviews[key] ?? value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label · ${displayedValue.toStringAsFixed(1)}'),
        Slider(
          value: displayedValue,
          min: minimum,
          max: maximum,
          divisions: divisions,
          onChanged: saving
              ? null
              : (value) => setState(() => sliderPreviews[key] = value),
          onChangeEnd: saving
              ? null
              : (value) {
                  setState(() => sliderPreviews.remove(key));
                  _update(updatePreferences(value));
                },
        ),
      ],
    );
  }

  String _backgroundLabel(
    AppLocalizations strings,
    ReaderBackground background,
  ) => switch (background) {
    ReaderBackground.paper => strings.paperBackground,
    ReaderBackground.sepia => strings.sepiaBackground,
    ReaderBackground.mint => strings.mintBackground,
    ReaderBackground.blue => strings.blueBackground,
    ReaderBackground.night => strings.nightBackground,
  };
}


class AppSettingsScope extends InheritedWidget {
  const AppSettingsScope({
    super.key,
    required this.preferences,
    required this.onChanged,
    required this.onStatistics,
    required super.child,
  });

  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onChanged;
  final VoidCallback? onStatistics;

  static AppSettingsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppSettingsScope>();

  @override
  bool updateShouldNotify(AppSettingsScope oldWidget) =>
      preferences != oldWidget.preferences ||
      onChanged != oldWidget.onChanged ||
      onStatistics != oldWidget.onStatistics;
}

class AppThemeButton extends StatelessWidget {
  const AppThemeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppSettingsScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: _appStrings(context).appTheme,
      icon: const Icon(Icons.palette_outlined, size: 20),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 36),
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AppearanceSettingsSheet(
          preferences: scope.preferences,
          onChanged: scope.onChanged,
        ),
      ),
    );
  }
}

class AppStatisticsButton extends StatelessWidget {
  const AppStatisticsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final action = AppSettingsScope.maybeOf(context)?.onStatistics;
    if (action == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: _appStrings(context).readingStatisticsTitle,
      icon: const Icon(Icons.query_stats_outlined, size: 20),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 36),
      onPressed: action,
    );
  }
}

class AppThemeSettingsSheet extends StatefulWidget {
  const AppThemeSettingsSheet({
    super.key,
    required this.preferences,
    required this.onChanged,
  });

  final AppPreferences preferences;
  final Future<void> Function(AppPreferences) onChanged;

  @override
  State<AppThemeSettingsSheet> createState() => _AppThemeSettingsSheetState();
}

class _AppThemeSettingsSheetState extends State<AppThemeSettingsSheet> {
  late AppPreferences preferences = widget.preferences;
  bool saving = false;

  Future<void> _update(AppPreferences value) async {
    final previous = preferences;
    setState(() {
      preferences = value;
      saving = true;
    });
    try {
      await widget.onChanged(value);
    } catch (error) {
      if (mounted) {
        setState(() => preferences = previous);
        ScaffoldMessenger.of(context).showTimedNotice(
          SnackBar(
            content: Text(
              _appStrings(context).appearanceSaveError(errorText(error)),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = _appStrings(context);
    const accentColors = <int>[
      0xff185d9b,
      0xff087f8c,
      0xff6750a4,
      0xffad1457,
      0xffb44e0c,
      0xff526168,
      0xff287342,
      0xff41478c,
    ];
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .78,
        child: Column(
          children: [
            AppBar(
              automaticallyImplyLeading: false,
              title: Text(strings.appTheme),
              actions: [
                if (saving)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Text(
                    strings.uiThemeColorsAndLanguage,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ThemeMode>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    initialValue: preferences.themeMode,
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text(strings.followSystem),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text(strings.lightTheme),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text(strings.darkTheme),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              _update(preferences.copyWith(themeMode: value));
                            }
                          },
                  ),
                  if (AppPreferences.geminiAvailable)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(strings.uiShowNotebookInNavigation),
                      subtitle: const Text('Gemini Notebook'),
                      value: preferences.showGemini,
                      onChanged: saving
                          ? null
                          : (value) => _update(
                              preferences.copyWith(showGemini: value),
                            ),
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.pureBlack),
                    value: preferences.pureBlack,
                    onChanged:
                        saving || preferences.themeMode == ThemeMode.light
                        ? null
                        : (value) => _update(
                            preferences.copyWith(pureBlack: value),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.accentColor,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final value in accentColors)
                        Semantics(
                          selected: preferences.accentColor == value,
                          child: IconButton(
                            tooltip: _swatchName(value, strings),
                            onPressed: saving
                                ? null
                                : () => _update(
                                    preferences.copyWith(accentColor: value),
                                  ),
                            icon: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  width: 2,
                                  color: preferences.accentColor == value
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Colors.transparent,
                                ),
                              ),
                              child: CircleAvatar(
                                backgroundColor: Color(value),
                                child: preferences.accentColor == value
                                    ? Icon(
                                        Icons.check,
                                        color: _inkFor(Color(value)),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.interfaceLanguage,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    initialValue: preferences.languageCode,
                    items: [
                      DropdownMenuItem(
                        value: 'system',
                        child: Text(strings.systemLanguage),
                      ),
                      DropdownMenuItem(
                        value: 'pt',
                        child: Text(strings.portuguese),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(strings.english),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              _update(
                                preferences.copyWith(languageCode: value),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
