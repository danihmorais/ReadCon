part of 'main.dart';

const readConPixKey = String.fromEnvironment('READCON_PIX_KEY');
const readConSupportEmail = String.fromEnvironment('READCON_SUPPORT_EMAIL');

List<({String id, String title, String body})> _bulletins(
  BuildContext context,
) => [
  (
    id: 'study-push-v1',
    title: _appStrings(context).reminderBulletinTitle,
    body: _appStrings(context).reminderBulletinBody,
  ),
  (
    id: 'split-screen',
    title: _appStrings(context).splitBulletinTitle,
    body: _appStrings(context).splitBulletinBody,
  ),
];

Widget _aboutButton(BuildContext context) => IconButton(
  tooltip: _appStrings(context).uiAboutTheEditor,
  icon: const Icon(Icons.info_outline),
  onPressed: () => _openEditorInfo(context),
);

Widget _bulletinButton(BuildContext context) => IconButton(
  tooltip: _appStrings(context).uiBulletinBoard,
  icon: const Icon(Icons.campaign_outlined),
  onPressed: () => _openBulletins(context),
);

bool supportUsesPix(Locale locale) => locale.languageCode == 'pt';

bool _supportConfigured(BuildContext context) {
  final locale = Localizations.localeOf(context);
  return supportUsesPix(locale)
      ? readConPixKey.trim().isNotEmpty
      : readConSupportEmail.trim().isNotEmpty;
}

String _supportLabel(BuildContext context) =>
    _appStrings(context).supportReadCon;

Widget _supportButton(BuildContext context) => IconButton(
  tooltip: _supportLabel(context),
  icon: const Icon(Icons.local_cafe_outlined),
  onPressed: () => _openSupportDialog(context),
);

void _openSupportDialog(BuildContext context) {
  final strings = _appStrings(context);
  final usesPix = supportUsesPix(Localizations.localeOf(context));
  final value = (usesPix ? readConPixKey : readConSupportEmail).trim();
  if (value.isEmpty) return;
  showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      scrollable: true,
      title: Text(strings.supportReadCon),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.supportDescription),
          const SizedBox(height: 16),
          Text(
            strings.supportPixLabel,
            style: Theme.of(dialog).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          SelectableText(value),
        ],
      ),
      actions: [
        if (usesPix)
          TextButton(
            onPressed: () async {
              try {
                await keys.Clipboard.setData(keys.ClipboardData(text: value));
                if (!context.mounted ||
                    !dialog.mounted ||
                    ModalRoute.of(dialog)?.isCurrent != true) {
                  return;
                }
                Navigator.of(dialog).pop();
                ScaffoldMessenger.of(context).showTimedNotice(
                  SnackBar(content: Text(strings.supportPixCopied)),
                );
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showTimedNotice(
                  SnackBar(content: Text(strings.supportPixCopyFailed)),
                );
              }
            },
            child: Text(strings.supportContactAction),
          )
        else
          TextButton(
            onPressed: () async {
              var opened = false;
              try {
                opened = await openLibraryLink(
                  Uri(
                    scheme: 'mailto',
                    path: value,
                    queryParameters: {'subject': strings.supportEmailSubject},
                  ),
                );
              } catch (_) {}
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context).showTimedNotice(
                  SnackBar(content: Text(strings.supportContactFailed)),
                );
              }
            },
            child: Text(strings.supportContactAction),
          ),
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(),
          child: Text(strings.close),
        ),
      ],
    ),
  );
}

List<Widget> _infoActions(
  BuildContext context, {
  bool includeStatistics = true,
  bool includeEditorInfo = true,
}) => [
  if (includeStatistics) const AppStatisticsButton(),
  const AppThemeButton(),
  _bulletinButton(context),
  if (_supportConfigured(context)) _supportButton(context),
  if (includeEditorInfo) _aboutButton(context),
];

String readConVersionLabel(
  AppLocalizations strings,
  Uri uri, {
  String production = const String.fromEnvironment('READCON_BUILD_VERSION'),
  String preview = const String.fromEnvironment('READCON_TEST_VERSION'),
}) {
  final testing = uri.pathSegments.contains('app-teste');
  final version = testing ? preview : production;
  if (version.isEmpty) return strings.buildLocal;
  final channel = testing ? strings.buildTesting : strings.buildProduction;
  return '$channel v$version';
}

void _openEditorInfo(BuildContext context) {
  final strings = _appStrings(context);
  showDialog<void>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(strings.uiAboutTheEditor),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(
            readConVersionLabel(strings, Uri.base),
            style: Theme.of(dialog).textTheme.bodyMedium,
          ),
        ),
        for (final (label, uri) in [
          (
            _appStrings(context).uiThirdPartyLicenses,
            Uri.base.resolve('notebook-assets/notices.txt'),
          ),
          (
            _appStrings(context).uiSourceCode,
            Uri.parse('https://github.com/danihmorais/ReadCon'),
          ),
        ])
          SimpleDialogOption(
            onPressed: () {
              launchUrl(uri, mode: LaunchMode.inAppBrowserView);
            },
            child: Text(label),
          ),
      ],
    ),
  );
}

Future<void> _enableNotifications(BuildContext context) async {
  final permission = await requestNotifications();
  final subscribed = permission == 'granted' && bulletinPushAvailable()
      ? await setBulletinPush(true)
      : null;
  if (!context.mounted) return;
  final strings = _appStrings(context);
  final message = switch (permission) {
    'granted' when subscribed != null && subscribed != 'ok' =>
      strings.notificationSubscriptionFailed,
    'granted' => strings.notificationsAllowed,
    'default' => null,
    _ => strings.notificationPermissionHint,
  };
  if (message != null) {
    ScaffoldMessenger.of(context).showTimedNotice(SnackBar(content: Text(message)));
  }
}

void _openBulletins(BuildContext context) {
  if (bulletinPushAvailable() && notificationStatus() == 'default') {
    unawaited(setBulletinPush(true));
  }
  saveDeviceValue('lastBulletin', _bulletins(context).first.id);
  showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(_appStrings(context).uiBulletinBoard),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _bulletins(dialog)) ...[
            Text(item.title, style: Theme.of(dialog).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(item.body),
            const SizedBox(height: 16),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: Text(_appStrings(context).close),
        ),
      ],
    ),
  );
}

void _announceBulletin(BuildContext context) {
  final item = _bulletins(context).first;
  if (deviceValue('lastBulletin') == item.id) {
    return;
  }
  ScaffoldMessenger.of(context).showTimedNotice(
    SnackBar(
      content: Text(item.title),
      action: SnackBarAction(
        label: _appStrings(context).uiViewAnnouncements,
        onPressed: () {
          if (context.mounted) _openBulletins(context);
        },
      ),
    ),
  );
  saveDeviceValue('lastBulletin', item.id);
}

class _DeviceSettings extends StatefulWidget {
  const _DeviceSettings();
  @override
  State<_DeviceSettings> createState() => _DeviceSettingsState();
}

class _DeviceSettingsState extends State<_DeviceSettings> {
  bool busy = false;
  String studyMessage = '';
  Map<String, dynamic>? plan = _studyPlan();

  Future<void> editStudy() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _StudyScheduleDialog(plan),
    );
    if (mounted && result != null) await saveStudy(result);
  }

  Future<void> saveStudy(Map<String, dynamic>? next) async {
    setState(() => busy = true);
    final result = await setStudyPush(next == null ? '' : jsonEncode(next));
    if (!mounted) return;
    setState(() {
      busy = false;
      plan = _studyPlan();
      studyMessage = switch (result) {
        'ok' => '',
        'denied' => _appStrings(context).notificationPermissionHint,
        'unsupported' => _appStrings(context).reminderIosHint,
        'pending' => _appStrings(context).reminderCancelPending,
        _ => _appStrings(context).reminderSaveFailed,
      };
    });
  }

  void toggle(String key, bool enabled) {
    if (saveDeviceValue(
      key,
      enabled
          ? 'on'
          : key == 'haptics'
          ? 'off'
          : '',
    )) {
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showTimedNotice(
        SnackBar(content: Text(_appStrings(context).uiLocalStorageUnavailable)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    shrinkWrap: true,
    padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
    children: [
      ListTile(
        leading: const Icon(Icons.devices),
        subtitle: Text(_appStrings(context).deviceSettingsSummary),
        title: Text(
          _appStrings(context).syncLocalVersion,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      if (bulletinPushAvailable()) ...[
        SwitchListTile(
          title: Text(_appStrings(context).uiStudyReminders),
          subtitle: Text(
            plan == null
                ? _appStrings(context).reminderSetupHint
                : _studySummary(context, plan!),
          ),
          value: plan != null,
          onChanged: busy ? null : (v) => v ? editStudy() : saveStudy(null),
        ),
        if (studyMessage.isNotEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Text(studyMessage)),
        if (plan != null)
          Wrap(
            children: [
              TextButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(_appStrings(context).uiEditSchedule),
                onPressed: busy ? null : editStudy,
              ),
              if ((plan!['pause'] as int) >
                  DateTime.now().millisecondsSinceEpoch ~/ 1000)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => saveStudy({...plan!, 'pause': 0}),
                  child: Text(_appStrings(context).studyResume),
                )
              else
                PopupMenuButton<int>(
                  enabled: !busy,
                  onSelected: (hours) => saveStudy({
                    ...plan!,
                    'pause':
                        DateTime.now().millisecondsSinceEpoch ~/ 1000 +
                        hours * 3600,
                  }),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 1,
                      child: Text(_appStrings(context).uiFor1Hour),
                    ),
                    PopupMenuItem(
                      value: 24,
                      child: Text(_appStrings(context).uiFor24Hours),
                    ),
                    PopupMenuItem(
                      value: 168,
                      child: Text(_appStrings(context).uiFor7Days),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(_appStrings(context).studyPause),
                  ),
                ),
            ],
          ),
      ],
      for (final group in {
        if (desktopBars(context))
          _appStrings(context).uiSidebar: sideLabels(context),
        _appStrings(context).uiCardEditor: {
          for (final id in [
            'tex',
            'code',
            'bold',
            'italic',
            'underline',
            'strike',
            'highlight',
            'inlineCode',
            'list',
            'ordered',
            'camera',
            'mic',
          ])
            id: _editorLabel(_appStrings(context), id),
        },
      }.entries)
        ExpansionTile(
          title: Text(group.key),
          children: [
            for (final item in group.value.entries)
              CheckboxListTile(
                title: Text(item.value),
                value: barVisible(context, item.key),
                onChanged: (v) => toggle('hide.${item.key}', v != true),
              ),
          ],
        ),
      SwitchListTile(
        title: Text(_appStrings(context).uiOpenLinksInASeparateWindow),
        subtitle: Text(_appStrings(context).popupLinksHint),
        value: deviceValue('popup') == 'on',
        onChanged: (v) => toggle('popup', v),
      ),
      SwitchListTile(
        title: Text(_appStrings(context).uiVibrateWhenReviewingFlashcards),
        subtitle: Text(_appStrings(context).reviewVibrationHint),
        value: deviceValue('haptics') != 'off',
        onChanged: (v) => toggle('haptics', v),
      ),
    ],
  );
}

String studyCalendar(
  String time,
  Set<String> days,
  DateTime now, [
  AppLocalizations? language,
]) {
  final strings = language ?? lookupAppLocalizations(const Locale('pt'));
  const names = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
  final parts = time.split(':').map(int.parse).toList();
  DateTime slot(int offset) =>
      DateTime(now.year, now.month, now.day + offset, parts.first, parts.last);
  final start = List.generate(
    8,
    slot,
  ).firstWhere((date) => date.isAfter(now) && days.contains('${date.weekday}'));
  final repeat = names.indexed
      .where((e) => days.contains('${e.$1 + 1}'))
      .map((e) => e.$2)
      .join(',');
  String date(DateTime value) =>
      value.toIso8601String().split('.').first.replaceAll(RegExp('[-:]'), '');
  return [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//ReadCon//Estudo//PT',
    'BEGIN:VEVENT',
    'UID:readcon-study-${now.microsecondsSinceEpoch}@readcon',
    'DTSTAMP:${date(now.toUtc())}Z',
    'DTSTART:${date(start)}',
    'DURATION:PT20M',
    'RRULE:FREQ=WEEKLY;BYDAY=$repeat',
    'SUMMARY:${strings.uiReviewFlashcardsInReadCon}',
    'BEGIN:VALARM',
    'TRIGGER:PT0S',
    'ACTION:DISPLAY',
    'DESCRIPTION:${strings.uiTimeToStudy}',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].join('\r\n');
}

bool supportsLinkWindow(Uri uri) =>
    ['https', 'http'].contains(uri.scheme) &&
    uri.host.isNotEmpty &&
    uri.userInfo.isEmpty;

Future<bool> openLibraryLink(Uri uri) async {
  if (!supportsLinkWindow(uri)) {
    if (!['mailto', 'tel'].contains(uri.scheme)) return false;
  } else if (deviceValue('popup') == 'on') {
    dynamic popup;
    try {
      popup = reader_search_window.openExternalSearchWindow();
      if (reader_search_window.navigateExternalSearchWindow(
        popup,
        uri.toString(),
      )) {
        return true;
      }
    } catch (_) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    reader_search_window.closeExternalSearchWindow(popup);
  }
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

bool desktopBars(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= 1024;

bool barVisible(BuildContext context, String key) =>
    deviceValue('hide.$key') != 'on';

Map<String, String> sideLabels(BuildContext context) {
  final strings = _appStrings(context);
  return {
    'search': strings.searchAnnotations,
    'stats': strings.statistics,
    'goal': strings.dailyGoal,
  };
}
