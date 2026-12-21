part of 'main.dart';

const _bulletins = [
  (
    id: 'study-push-v1',
    title: 'Lembretes mesmo com o app fechado',
    body:
        'Em Neste dispositivo, abra Lembretes de estudo. Escolha os dias, o intervalo e se quer receber avisos só quando houver revisões ou a meta estiver pendente.',
  ),
  (
    id: 'split-screen',
    title: 'Apostila e caderno lado a lado',
    body:
        'No tablet ou computador, use a tela dividida para escrever um resumo enquanto consulta o PDF.',
  ),
];

void _openBulletins(BuildContext context) {
  saveDeviceValue('lastBulletin', _bulletins.first.id);
  showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Quadro de avisos'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in _bulletins) ...[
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
          child: const Text('Fechar'),
        ),
      ],
    ),
  );
}

void _announceBulletin(BuildContext context) {
  final item = _bulletins.first;
  if (deviceValue('bulletins') != 'on' ||
      deviceValue('lastBulletin') == item.id) {
    return;
  }
  ScaffoldMessenger.of(context).showTimedNotice(
    SnackBar(
      content: Text(item.title),
      action: SnackBarAction(
        label: 'Ver avisos',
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
  String time = deviceValue('reminder');
  final days =
      (deviceValue('reminderDays').isEmpty
              ? '1234567'
              : deviceValue('reminderDays'))
          .split('')
          .toSet();
  String status = notificationStatus();
  bool busy = false;
  String pushMessage = '';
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
      time = deviceValue('reminder');
      status = notificationStatus();
      studyMessage = switch (result) {
        'ok' => '',
        'denied' => 'Permita notificações nas configurações do navegador.',
        'unsupported' => 'No iPhone, abra o app pela Tela de Início.',
        'pending' =>
          'Desativado aqui. O cancelamento será repetido ao reconectar.',
        _ => 'Não foi possível salvar. Confira sua conexão e tente de novo.',
      };
    });
  }

  Future<void> configurePush(bool enabled) async {
    setState(() => busy = true);
    final result = await setBulletinPush(enabled);
    if (!mounted) return;
    setState(() {
      busy = false;
      status = notificationStatus();
      pushMessage = switch (result) {
        'ok' => '',
        'denied' => 'Permita notificações nas configurações do navegador.',
        'unsupported' =>
          'Indisponível neste navegador. No iPhone, abra pela Tela de Início.',
        'pending' =>
          'Avisos pausados. O cancelamento será repetido ao abrir o app com internet.',
        _ =>
          'Não foi possível concluir. Verifique sua conexão e tente novamente.',
      };
    });
  }

  Future<void> configure(bool enabled) async {
    String value = '';
    if (enabled) {
      final parts = time.split(':');
      final selected = await showTimePicker(
        context: context,
        initialTime: time.isEmpty
            ? const TimeOfDay(hour: 19, minute: 0)
            : TimeOfDay(
                hour: int.parse(parts.first),
                minute: int.parse(parts.last),
              ),
      );
      if (!mounted || selected == null) return;
      value =
          '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    }
    setState(() => busy = true);
    final result = await setReminder(value);
    if (!mounted) return;
    setState(() {
      busy = false;
      status = result;
      time = deviceValue('reminder');
    });
  }

  void toggle(String key, bool enabled) {
    if (saveDeviceValue(key, enabled ? 'on' : '')) {
      setState(() {});
    } else {
      ScaffoldMessenger.of(context).showTimedNotice(
        const SnackBar(content: Text('Armazenamento local indisponível.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    leading: const Icon(Icons.devices),
    subtitle: const Text('Avisos, lembretes, vibração e atalhos'),
    title: const Text('Neste dispositivo'),
    children: [
      if (bulletinPushAvailable()) ...[
        SwitchListTile(
          title: const Text('Lembretes de estudo'),
          subtitle: Text(
            plan == null
                ? 'Escolha a frequência e os dias, mesmo com o app fechado.'
                : _studySummary(plan!),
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
                label: const Text('Editar horários'),
                onPressed: busy ? null : editStudy,
              ),
              if ((plan!['pause'] as int) >
                  DateTime.now().millisecondsSinceEpoch ~/ 1000)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => saveStudy({...plan!, 'pause': 0}),
                  child: const Text('Retomar'),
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
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 1, child: Text('Por 1 hora')),
                    PopupMenuItem(value: 24, child: Text('Por 24 horas')),
                    PopupMenuItem(value: 168, child: Text('Por 7 dias')),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text('Pausar'),
                  ),
                ),
            ],
          ),
      ],
      ListTile(
        leading: const Icon(Icons.campaign_outlined),
        title: const Text('Quadro de avisos'),
        subtitle: const Text('Consulte as novidades e dicas do ReadCon.'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _openBulletins(context),
      ),
      SwitchListTile(
        title: const Text('Mostrar novos avisos ao abrir o app'),
        subtitle: const Text('Um alerta por novidade neste dispositivo.'),
        value: deviceValue('bulletins') == 'on',
        onChanged: (value) {
          toggle('bulletins', value);
          if (value) _announceBulletin(context);
        },
      ),
      SwitchListTile(
        title: const Text('Receber avisos gerais do ReadCon'),
        subtitle: Text(
          pushMessage.isNotEmpty
              ? pushMessage
              : !bulletinPushAvailable()
              ? 'Em breve. Por enquanto, consulte o quadro de avisos.'
              : 'Mesmo com o app fechado. Usa o Firebase do Google e um identificador desta instalação.',
        ),
        value: deviceValue('push') == 'on',
        onChanged: busy || !bulletinPushAvailable() ? null : configurePush,
      ),
      ExpansionTile(
        title: const Text('Sobre o editor'),
        children: [
          for (final (label, file) in [
            ('Licenças de terceiros', 'notices.txt'),
            ('Código-fonte', 'sources.tar.gz'),
          ])
            ListTile(
              title: Text(label),
              onTap: () => launchUrl(Uri.base.resolve('notebook-assets/$file')),
            ),
        ],
      ),
      for (final group in {
        if (desktopBars(context)) 'Barra lateral': sideLabels(context),
        'Editor de cartões': editorLabels,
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
        title: const Text('Links em janela separada'),
        subtitle: const Text(
          'Para links de anotações e catálogos. Se a janela for bloqueada, o navegador abre o link normalmente.',
        ),
        value: deviceValue('popup') == 'on',
        onChanged: (v) => toggle('popup', v),
      ),
      SwitchListTile(
        title: const Text('Vibrar ao revisar flashcards'),
        subtitle: const Text(
          'Uma vibração curta ao avaliar sua resposta, se o aparelho permitir.',
        ),
        value: deviceValue('haptics') == 'on',
        onChanged: (v) => toggle('haptics', v),
      ),
      if (plan == null)
        SwitchListTile(
          title: const Text('Lembrete local com o app aberto'),
          subtitle: Text(
            status == 'error'
                ? 'Não foi possível salvar neste navegador.'
                : time.isEmpty
                ? 'Escolha o horário e os dias da semana.'
                : status == 'granted'
                ? 'O navegador pode avisar enquanto o ReadCon estiver em uso ou em segundo plano.'
                : 'Para receber notificações, permita os avisos no navegador.',
          ),
          value: time.isNotEmpty,
          onChanged: busy ? null : configure,
        ),
      if (plan == null && time.isNotEmpty) ...[
        ListTile(
          leading: const Icon(Icons.schedule),
          title: Text('Horário local · $time'),
          trailing: const Icon(Icons.edit_outlined),
          onTap: busy ? null : () => configure(true),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final (i, label) in [
              'Seg',
              'Ter',
              'Qua',
              'Qui',
              'Sex',
              'Sáb',
              'Dom',
            ].indexed)
              FilterChip(
                label: Text(label),
                selected: days.contains('${i + 1}'),
                showCheckmark: false,
                onSelected: (active) {
                  final next = Set.of(days);
                  if (active) {
                    next.add('${i + 1}');
                  } else {
                    next.remove('${i + 1}');
                  }
                  if (next.isEmpty) {
                    ScaffoldMessenger.of(context).showTimedNotice(
                      const SnackBar(
                        content: Text(
                          'Escolha pelo menos um dia ou desative o lembrete.',
                        ),
                      ),
                    );
                    return;
                  }
                  if (saveDeviceValue(
                    'reminderDays',
                    (next.toList()..sort()).join(),
                  )) {
                    setState(() {
                      days
                        ..clear()
                        ..addAll(next);
                    });
                  }
                },
              ),
          ],
        ),
        ListTile(
          leading: const Icon(Icons.event_available_outlined),
          title: const Text('Adicionar à agenda'),
          subtitle: const Text(
            'Para receber avisos com o ReadCon fechado, importe o evento na agenda. Altere ou exclua essa cópia pela agenda.',
          ),
          onTap: () => _saveDocument(
            context,
            'ReadCon.ics',
            studyCalendar(time, days, DateTime.now()),
          ),
        ),
      ],
    ],
  );
}

String studyCalendar(String time, Set<String> days, DateTime now) {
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
    'SUMMARY:Revisar flashcards no ReadCon',
    'BEGIN:VALARM',
    'TRIGGER:PT0S',
    'ACTION:DISPLAY',
    'DESCRIPTION:Hora de estudar',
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
    'updates': strings.checkForUpdates,
    'stats': strings.statistics,
    'goal': strings.dailyGoal,
  };
}

const editorLabels = {
  'tex': 'TeX',
  'code': 'Código',
  'bold': 'Negrito',
  'italic': 'Itálico',
  'list': 'Lista',
  'ordered': 'Lista numerada',
  'camera': 'Tirar foto',
  'mic': 'Gravar áudio',
};
