part of 'main.dart';

class _DeviceSettings extends StatefulWidget {
  const _DeviceSettings();
  @override
  State<_DeviceSettings> createState() => _DeviceSettingsState();
}

class _DeviceSettingsState extends State<_DeviceSettings> {
  String time = deviceValue('reminder');
  String status = notificationStatus();
  bool busy = false;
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Armazenamento local indisponível.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    leading: const Icon(Icons.devices),
    title: const Text('Neste dispositivo'),
    children: [
      if (!desktopBars(context))
        const Text(
          'A barra lateral aparece em janelas a partir de 1024 px. O editor pode ser personalizado em qualquer tela.',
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
        title: const Text('Vibrar ao avaliar'),
        subtitle: const Text('Em dispositivos compatíveis'),
        value: deviceValue('haptics') == 'on',
        onChanged: (v) => toggle('haptics', v),
      ),
      SwitchListTile(
        title: const Text('Lembrete de estudo'),
        subtitle: Text(
          status == 'error'
              ? 'Não foi possível salvar neste navegador.'
              : time.isEmpty
              ? 'Uma vez por dia com o app aberto.'
              : status == 'granted'
              ? 'Notificação com o app aberto.'
              : 'Aviso apenas no app. Confira a permissão do navegador.',
        ),
        value: time.isNotEmpty,
        onChanged: busy ? null : configure,
      ),
      if (time.isNotEmpty)
        ListTile(
          leading: const Icon(Icons.schedule),
          title: Text('Horário local · $time'),
          onTap: busy ? null : () => configure(true),
        ),
    ],
  );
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
