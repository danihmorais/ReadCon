part of 'main.dart';

String _studyClock(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

List<String> _studyDays(BuildContext context) => [
  _appStrings(context).uiMon,
  _appStrings(context).uiTue,
  _appStrings(context).uiWed,
  _appStrings(context).uiThu,
  _appStrings(context).uiFri,
  _appStrings(context).uiSat,
  _appStrings(context).uiSun,
];

Map<String, dynamic>? _studyPlan() => decodeStudyPlan(deviceValue('studyPlan'));

Map<String, dynamic>? decodeStudyPlan(String raw) {
  if (raw.isEmpty) return null;
  try {
    final plan = jsonDecode(raw);
    if (plan is! Map<String, dynamic>) return null;
    final start = plan['start'];
    final end = plan['end'];
    final interval = plan['interval'];
    final days = plan['days'];
    final pause = plan['pause'] ?? 0;
    if (start is! int || start < 0 || start >= 1440 ||
        end is! int || end < 0 || end >= 1440 ||
        interval is! int ||
        (interval != 0 && (interval < 15 || interval > 720 || start + interval > end)) ||
        days is! String || !RegExp(r'^[1-7]{1,7}$').hasMatch(days) ||
        pause is! int || pause < 0 || pause > 8640000000000) {
      return null;
    }
    return {...plan, 'pause': pause};
  } on FormatException {
    return null;
  }
}

String _studySummary(BuildContext context, Map<String, dynamic> plan) {
  final start = _studyClock(plan['start'] as int);
  final frequency = plan['interval'] == 0
      ? _appStrings(context).reminderAt(start)
      : _appStrings(context).reminderInterval(
          start,
          _studyClock(plan['end'] as int),
          plan['interval'],
        );
  final selected = plan['days'] as String;
  final weekdays = _studyDays(context);
  final days = selected == '1234567'
      ? _appStrings(context).uiEveryDay
      : selected.split('').map((d) => weekdays[int.parse(d) - 1]).join(', ');
  final until = DateTime.fromMillisecondsSinceEpoch(
    (plan['pause'] as int) * 1000,
  );
  if (until.isAfter(DateTime.now())) {
    return _appStrings(context).reminderPaused(
      until.day,
      until.month,
      _studyClock(until.hour * 60 + until.minute),
      frequency,
    );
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
    final local = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$')
        .firstMatch(deviceValue('reminder'));
    final oldDays = deviceValue('reminderDays').replaceAll(RegExp('[^1-7]'), '');
    start = plan?['start'] as int? ??
        (local == null ? 540 : int.parse(local[1]!) * 60 + int.parse(local[2]!));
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
        ? _appStrings(context).uiChooseAtLeastOneDay
        : repeat && (interval < 15 || interval > 720)
        ? _appStrings(context).reminderIntervalError
        : repeat && start + interval > end
        ? _appStrings(context).reminderEndError
        : null;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return AlertDialog(
      scrollable: true,
      title: Text(_appStrings(context).uiStudyReminders),
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_appStrings(context).reminderTimeZoneHint),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              children: [
                for (final value in choices)
                  ChoiceChip(
                    label: Text(
                      value == 0
                          ? _appStrings(context).uiOnceADay
                          : value == 30
                          ? _appStrings(context).shortMinutes(value)
                          : _appStrings(context).shortHours(value ~/ 60),
                    ),
                    selected: !custom && interval == value,
                    onSelected: (_) => setState(() {
                      custom = false;
                      interval = value;
                    }),
                  ),
                ChoiceChip(
                  label: Text(_appStrings(context).uiCustomize),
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
                decoration: InputDecoration(
                  labelText: _appStrings(context).uiIntervalInMinutes,
                ),
                onChanged: (v) =>
                    setState(() => interval = int.tryParse(v) ?? -1),
              ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => pick(true),
                  child: Text(
                    '${repeat ? _appStrings(context).uiStart : _appStrings(context).uiTime} · ${_studyClock(start)}',
                  ),
                ),
                if (repeat)
                  TextButton(
                    onPressed: () => pick(false),
                    child: Text(
                      _appStrings(context).reminderEnd(_studyClock(end)),
                    ),
                  ),
              ],
            ),
            if (repeat && error == null)
              Text(
                _appStrings(
                  context,
                ).uiUpToRemindersPerSelectedDay(1 + (end - start) ~/ interval),
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final (i, label) in _studyDays(context).indexed)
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
            Text(_appStrings(context).uiWhenToNotify),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_appStrings(context).uiFlashcardsAreDueForReview),
              value: cards,
              onChanged: (v) => setState(() => cards = v == true),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_appStrings(context).uiReadingGoalHasNotBeenMet),
              value: goal,
              onChanged: (v) => setState(() => goal = v == true),
            ),
            Text(
              cards || goal
                  ? _appStrings(context).reminderFilterHint
                  : _appStrings(context).reminderNoFilters,
            ),
            if (pause > now)
              TextButton(
                onPressed: () => setState(() => pause = 0),
                child: Text(_appStrings(context).uiResumeOnSave),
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
          child: Text(_appStrings(context).cancel),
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
          child: Text(
            widget.plan == null
                ? _appStrings(context).uiEnable
                : _appStrings(context).saveButton,
          ),
        ),
      ],
    );
  }
}
