part of 'main.dart';

String _studyClock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

const _studyDays = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

Map<String, dynamic>? _studyPlan() {
  try {
    final raw = deviceValue('studyPlan');
    if (raw.isNotEmpty) return jsonDecode(raw) as Map<String, dynamic>;
  } catch (_) {
    return null;
  }
  return null;
}

String _studySummary(Map<String, dynamic> plan) {
  final start = _studyClock(plan['start'] as int);
  final frequency = plan['interval'] == 0
      ? 'Às $start'
      : '$start – ${_studyClock(plan['end'] as int)} · a cada ${plan['interval']} min';
  final selected = plan['days'] as String;
  final days = selected == '1234567'
      ? 'Todos os dias'
      : selected.split('').map((d) => _studyDays[int.parse(d) - 1]).join(', ');
  final until = DateTime.fromMillisecondsSinceEpoch(
    (plan['pause'] as int) * 1000,
  );
  if (until.isAfter(DateTime.now())) {
    return 'Pausado até ${until.day}/${until.month} às ${_studyClock(until.hour * 60 + until.minute)}\n$frequency';
  }
  return '$days\n$frequency';
}

class _StudyScheduleDialog extends StatefulWidget {
  const _StudyScheduleDialog(this.plan);
  final Map<String, dynamic>? plan;

  @override
  State<_StudyScheduleDialog> createState() => _StudyScheduleDialogState();
}

class _StudyScheduleDialogState extends State<_StudyScheduleDialog> {
  late int start;
  late int end;
  late int interval;
  late Set<String> days;
  late bool goal;
  late bool cards;
  late int pause;
  static const choices = [0, 30, 60, 120, 180];
  late bool custom;
  late final TextEditingController minutes;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    final local = deviceValue('reminder').split(':');
    final oldDays = deviceValue('reminderDays');
    start =
        plan?['start'] as int? ??
        (local.length == 2
            ? int.parse(local.first) * 60 + int.parse(local.last)
            : 540);
    end = plan?['end'] as int? ?? math.max(start, 1260);
    interval = plan?['interval'] as int? ?? 0;
    days = (plan?['days'] as String? ?? (oldDays.isEmpty ? '1234567' : oldDays))
        .split('')
        .toSet();
    goal = plan?['goal'] == true;
    cards = plan?['cards'] == true;
    pause = plan?['pause'] as int? ?? 0;
    custom = !choices.contains(interval);
    minutes = TextEditingController(text: custom ? '$interval' : '45');
  }

  @override
  void dispose() {
    minutes.dispose();
    super.dispose();
  }

  Future<void> pick(bool first) async {
    final value = first ? start : end;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60, minute: value % 60),
    );
    if (!mounted || picked == null) return;
    setState(() {
      final result = picked.hour * 60 + picked.minute;
      if (first) {
        start = result;
      } else {
        end = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repeat = custom || interval != 0;
    final error = days.isEmpty
        ? 'Escolha pelo menos um dia.'
        : repeat && (interval < 15 || interval > 720)
        ? 'Use um intervalo de 15 a 720 minutos.'
        : repeat && start + interval > end
        ? 'Escolha um fim que permita ao menos duas notificações no mesmo dia.'
        : null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return AlertDialog(
      scrollable: true,
      title: const Text('Lembretes de estudo'),
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Mesmo com o app fechado, no horário local deste aparelho.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: [
                for (final value in choices)
                  ChoiceChip(
                    label: Text(
                      value == 0
                          ? 'Uma vez ao dia'
                          : value == 30
                          ? '30 min'
                          : '${value ~/ 60} h',
                    ),
                    selected: !custom && interval == value,
                    onSelected: (_) => setState(() {
                      custom = false;
                      interval = value;
                    }),
                  ),
                ChoiceChip(
                  label: const Text('Personalizar'),
                  selected: custom,
                  onSelected: (_) => setState(() {
                    custom = true;
                    interval = int.tryParse(minutes.text) ?? -1;
                  }),
                ),
              ],
            ),
            if (custom)
              TextField(
                controller: minutes,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Intervalo em minutos',
                ),
                onChanged: (v) =>
                    setState(() => interval = int.tryParse(v) ?? -1),
              ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => pick(true),
                  child: Text(
                    '${repeat ? 'Início' : 'Horário'} · ${_studyClock(start)}',
                  ),
                ),
                if (repeat)
                  TextButton(
                    onPressed: () => pick(false),
                    child: Text('Fim · ${_studyClock(end)}'),
                  ),
              ],
            ),
            if (repeat && error == null)
              Text(
                'Até ${1 + (end - start) ~/ interval} lembretes por dia escolhido.',
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final (i, label) in _studyDays.indexed)
                  FilterChip(
                    label: Text(label),
                    selected: days.contains('${i + 1}'),
                    showCheckmark: false,
                    onSelected: (v) => setState(() {
                      if (v) {
                        days.add('${i + 1}');
                      } else {
                        days.remove('${i + 1}');
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Quando avisar'),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Há flashcards para revisar'),
              value: cards,
              onChanged: (v) => setState(() => cards = v == true),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Falta cumprir a meta de leitura'),
              value: goal,
              onChanged: (v) => setState(() => goal = v == true),
            ),
            Text(
              cards || goal
                  ? 'Você será avisado se pelo menos uma condição estiver pendente.'
                  : 'Sem filtros, você recebe um lembrete em cada horário.',
            ),
            if (pause > now)
              TextButton(
                onPressed: () => setState(() => pause = 0),
                child: const Text('Retomar ao salvar'),
              ),
            const SizedBox(height: 12),
            Text(
              'O Firebase entrega as notificações. O ReadCon salva no servidor o identificador da instalação, horários e fuso.'
              '${cards ? ' Inclui o horário da próxima revisão.' : ''}'
              '${goal ? ' Inclui a data de conclusão da meta.' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (deviceValue('reminder').isNotEmpty)
              const Text(
                'Ao ativar, este plano substitui o lembrete local. Eventos já importados na agenda continuam lá.',
              ),
            if (error != null)
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: error != null
              ? null
              : () => Navigator.pop(context, <String, dynamic>{
                  'start': start,
                  'end': repeat ? end : math.max(start, 1260),
                  'interval': interval,
                  'days': (days.toList()..sort()).join(),
                  'goal': goal,
                  'cards': cards,
                  'pause': pause > now ? pause : 0,
                }),
          child: Text(widget.plan == null ? 'Ativar' : 'Salvar'),
        ),
      ],
    );
  }
}
