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
