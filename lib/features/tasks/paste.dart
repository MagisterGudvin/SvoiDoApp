import 'package:svoido/features/tasks/schedule_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/features/tasks/task.dart';
import 'package:svoido/features/tasks/smart_input.dart';

final _bullet = RegExp(r'^(?:(?:[-*+•–]|\d{1,4}[.)])\s+)?(?:\[[ xX]\]\s+)?');
List<String> pasteLines(String text) => text
    .split(RegExp(r'[\r\n]+'))
    .map((line) => line.trim().replaceFirst(_bullet, '').trim())
    .where((line) => line.isNotEmpty)
    .toList();

typedef PastePlan = ({List<TaskDraft> tasks, List<String> steps});

Future<PastePlan?> previewPaste(
  BuildContext context,
  String raw,
  TaskDraft base,
  List<PersonalList> lists,
  bool smart, {
  List<int> times = defaultTimes,
}) async {
  final s = context.words;
  final lines = pasteLines(raw);
  if (lines.isEmpty ||
      lines.length > 500 ||
      raw.contains('\u0000') ||
      raw.length > 1048576) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.badText)));
    return null;
  }
  final selected = List.filled(lines.length, true);
  final parsed = List.filled(lines.length, false);
  final now = DateTime.now();
  List<InputHint> hintsFor(String line) =>
      smart ? smartHints(line, now, lists, times: times) : <InputHint>[];
  final parsedLines = lines.map(hintsFor).toList();
  var target = base.listId;
  TaskDraft draft(int index) {
    final source = lines[index];
    final hints = parsed[index] ? parsedLines[index] : <InputHint>[];
    final values = {for (final h in hints) h.type: h.value};
    final repeat = values[HintType.repeat]?.split('@');
    return TaskDraft(
      title: hints.isEmpty ? source : cleanedTitle(source, hints),
      listId: values[HintType.list] ?? target,
      important: base.important || values.containsKey(HintType.important),
      dueDay: values[HintType.due] ?? repeat?.elementAtOrNull(1) ?? base.dueDay,
      reminder: values[HintType.alarm] ?? base.reminder,
      recurrence: repeat?.first ?? base.recurrence,
      myDay: base.myDay,
      note: base.note,
    );
  }

  return showDialog<PastePlan>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, refresh) {
        final seen = <String>{};
        final duplicate = {
          for (var i = 0; i < lines.length; i++)
            if (selected[i] && !seen.add(lines[i].toLowerCase())) i,
        };
        final indexes = [
          for (var i = 0; i < lines.length; i++)
            if (selected[i]) i,
        ];
        final valid =
            indexes.isNotEmpty &&
            indexes.length <= 500 &&
            indexes.every(
              (i) =>
                  lines[i].trim().isNotEmpty &&
                  lines[i].runes.length <= 500 &&
                  draft(i).title.isNotEmpty,
            );
        void finish(int mode) {
          final first = draft(indexes.first);
          final rest = indexes.skip(1).map((i) => lines[i]).toList();
          Navigator.pop(dialog, (
            tasks: mode == 0
                ? indexes.map(draft).toList()
                : [
                    TaskDraft(
                      title: first.title,
                      listId: first.listId,
                      important: first.important,
                      dueDay: first.dueDay,
                      reminder: first.reminder,
                      recurrence: first.recurrence,
                      myDay: first.myDay,
                      note: [
                        if (first.note.isNotEmpty) first.note,
                        if (mode == 1) ...rest,
                      ].join('\n'),
                    ),
                  ],
            steps: mode == 2 ? rest : <String>[],
          ));
        }

        return Dialog.fullscreen(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  s.pasteList,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(s.textLimit),
                DropdownButton<String>(
                  isExpanded: true,
                  value: target ?? '',
                  items: [
                    DropdownMenuItem(value: '', child: Text(s.inbox)),
                    for (final l in lists)
                      DropdownMenuItem(
                        value: l.id,
                        child: Text(l.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => refresh(() => target = v == '' ? null : v),
                ),
                ...List.generate(lines.length, (i) {
                  final hints = parsedLines[i];
                  return Column(
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: selected[i],
                            onChanged: (v) => refresh(() => selected[i] = v!),
                          ),
                          Expanded(
                            child: TextFormField(
                              initialValue: lines[i],
                              onChanged: (v) => refresh(() {
                                lines[i] = v;
                                parsedLines[i] = hintsFor(v);
                                parsed[i] = false;
                              }),
                              decoration: InputDecoration(
                                helperText: duplicate.contains(i)
                                    ? s.repeatedLine
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (hints.isNotEmpty)
                        FilterChip(
                          selected: parsed[i],
                          label: Text(
                            hints
                                .map(
                                  (h) => h.type == HintType.list
                                      ? lines[i].substring(h.start, h.end)
                                      : h.type == HintType.important
                                      ? s.important
                                      : h.type == HintType.repeat
                                      ? repeatLabel(
                                          context,
                                          h.value.split('@').first,
                                        )
                                      : h.type == HintType.alarm
                                      ? reminderLabel(context, h.value)
                                      : h.value,
                                )
                                .join(' · '),
                          ),
                          onSelected: (v) => refresh(() => parsed[i] = v),
                        ),
                    ],
                  );
                }),
                if (indexes.length > 1)
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: valid ? () => finish(1) : null,
                          child: Text(s.singleNote),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: valid ? () => finish(2) : null,
                          child: Text(s.withSteps),
                        ),
                      ),
                    ],
                  ),
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: valid ? () => finish(0) : null,
                  child: Text('${s.saveBatch} (${indexes.length})'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
