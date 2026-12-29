part of 'main.dart';

extension Exercise on FieldDraft {
  List<String> get choices => value.split('|').map((v) => v.trim()).toList();
  bool get interactive => kind == 'choice' || kind == 'blank';
  String get correct => kind == 'choice' ? choices.first : value.trim();
  bool matches(String answer) =>
      answer.trim().toLowerCase() == correct.toLowerCase();
}

class _Exercise extends StatefulWidget {
  const _Exercise(
    this.field,
    this.revealed, {
    super.key,
    this.drafts,
    this.onEdit,
    required this.onSelection,
  });
  final Map<String, dynamic>? drafts;
  final VoidCallback? onEdit;
  final ValueChanged<String> onSelection;
  final FieldDraft field;
  final bool revealed;
  @override
  State<_Exercise> createState() => _ExerciseState();
}

class _ExerciseState extends State<_Exercise> {
  late final List<dynamic>? draft = _readDraft();
  List<dynamic>? _readDraft() {
    final value = widget.drafts?[widget.field.name];
    if (value is! List || value.length != 3 || value[0] is! String ||
        value[1] is! bool || value[2] is! List ||
        (value[2] as List).any((item) => item is! String)) {
      return null;
    }
    return value;
  }
  late final options = draft == null
      ? (widget.field.choices..shuffle())
      : List<String>.from(draft![2]);
  late String answer = draft?[0] ?? '';
  TextEditingController? _input;

  TextEditingController _createInput() {
    final controller = TextEditingController(text: answer);
    controller.addListener(() {
      final selection = controller.selection;
      widget.onSelection(selection.isValid && !selection.isCollapsed
          ? selection.textInside(controller.text)
          : '');
    });
    return controller;
  }

  @override
  void dispose() {
    _input?.dispose();
    super.dispose();
  }

  late bool checked = draft?[1] ?? false;
  void edit(VoidCallback update) {
    setState(update);
    widget.drafts?[widget.field.name] = [answer, checked, options];
    widget.onEdit?.call();
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final show = checked || widget.revealed;
    return SelectionArea(
      key: ValueKey(widget.revealed),
      onSelectionChanged: (content) => widget.onSelection(content?.plainText ?? ''),
      child: Column(
        children: [
          if (field.kind == 'choice')
            Wrap(
              spacing: 6,
              children: [
                for (final option in options)
                  ChoiceChip(
                    label: Text(option),
                    selected: option == answer,
                    onSelected: widget.revealed
                        ? null
                        : (_) => edit(() {
                            answer = option;
                            checked = true;
                          }),
                  ),
              ],
            )
          else
            TextFormField(
              controller: _input ??= _createInput(),
              readOnly: widget.revealed,
              decoration: InputDecoration(
                labelText: field.name,
                suffixIcon: IconButton(
                  tooltip: _appStrings(context).bridgeCheck,
                  icon: const Icon(Icons.check),
                  onPressed: widget.revealed ? null : () => edit(() => checked = true),
                ),
              ),
              onChanged: (v) => edit(() {
                answer = v;
                checked = false;
              }),
              onFieldSubmitted: (_) => edit(() => checked = true),
            ),
          if (show)
            Text(
              field.matches(answer)
                  ? _appStrings(context).uiCorrect
                  : _appStrings(context).uiAnswer(field.correct),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
        ],
      ),
    );
  }
}

class _MarkedImage extends StatelessWidget {
  const _MarkedImage(
    this.item,
    this.field, {
    super.key,
    this.change,
    this.revealed = false,
  });
  final FieldDraft field;
  final FlashcardMedia item;
  final VoidCallback? change;
  final bool revealed;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      GestureDetector(
        onTapUp: change == null
            ? null
            : (details) {
                field.x = details.localPosition.dx / 200;
                field.y = details.localPosition.dy / 160;
                change!();
              },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            _cardImage(item, width: 200, height: 160),
            if (field.x != null)
              Positioned(
                left: 200 * field.x! - 10,
                top: 160 * field.y! - 10,
                child: const CircleAvatar(
                  radius: 10,
                  backgroundColor: Colors.red,
                  child: Icon(Icons.add, color: Colors.white, size: 15),
                ),
              ),
          ],
        ),
      ),
      if (change != null)
        TextFormField(
          initialValue: field.caption,
          decoration: InputDecoration(
            labelText: _appStrings(context).uiTapTheImageAndEnterACaption,
          ),
          onChanged: (s) {
            field.caption = s;
            change!();
          },
        )
      else if (revealed)
        Text(field.caption),
    ],
  );
}
