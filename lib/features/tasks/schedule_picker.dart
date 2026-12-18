import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/common.dart';
import 'package:svoido/app/design.dart';

const reminderChannel = MethodChannel('app.svoido.android/reminders');

// Imported dates can be valid but outside the Material calendar range.
// Only change the picker cursor. Cancelling leaves the recorded date intact.
DateTime pickerStart(
  String? current,
  DateTime fallback,
  DateTime first,
  DateTime last,
) {
  final candidate = DateTime.tryParse(current ?? '');
  if (candidate == null ||
      candidate.isBefore(first) ||
      DateUtils.dateOnly(candidate).isAfter(DateUtils.dateOnly(last))) {
    return fallback;
  }
  return candidate;
}

String reminderLabel(BuildContext context, String time) {
  final date = DateTime.parse(time);
  return '${MaterialLocalizations.of(context).formatCompactDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
}

Future<String?> pickReminder(BuildContext context, String? current) async {
  final s = context.words;
  final option = await choose(context, '${s.reminder}\n${s.alarmDelay}', [
    (value: 0, label: s.inHour),
    (value: 1, label: '${s.tomorrow} · 09:00'),
    (value: 7, label: '${s.nextWeek} · 09:00'),
    (value: -1, label: s.customTime),
    (value: -2, label: s.noReminder),
  ]);
  if (option == null || !context.mounted) return null;
  if (option == -2) return '';
  final now = DateTime.now();
  var when = option == 0
      ? now.add(const Duration(hours: 1))
      : DateTime(now.year, now.month, now.day + option, 9);
  if (option == -1) {
    final last = DateTime(2200, 12, 31);
    final start = pickerStart(
      current,
      now.add(const Duration(hours: 1)),
      now,
      last,
    );
    final date = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: now,
      lastDate: last,
    );
    if (date == null || !context.mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(start),
    );
    if (time == null || !context.mounted) return null;
    when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }
  return validateReminder(context, when);
}

Future<String?> validateReminder(BuildContext context, DateTime when) async {
  final s = context.words;
  if (!DateTime(
    when.year,
    when.month,
    when.day,
    when.hour,
    when.minute,
  ).isAfter(DateTime.now())) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(s.futureTime)));
    return null;
  }
  try {
    if (await reminderChannel.invokeMethod<bool>('permission') != true) {
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => SvoiDoDesign.dialog(
            title: Text(s.reminder),
            content: Text(s.enableAlerts),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(s.close),
              ),
            ],
          ),
        );
      }
      return null;
    }
  } on PlatformException {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.alarmError)));
    }
    return null;
  }
  return when.toIso8601String().substring(0, 16);
}

String repeatLabel(BuildContext context, String? rule) {
  final s = context.words;
  final days = s.dayNames.split(',');
  return switch (rule?.split(':').first) {
    'daily' => s.daily,
    'weekdays' => s.weekdays,
    'weekly' => s.weekly,
    'monthly' => s.monthly,
    'yearly' => s.yearly,
    'interval' => '${s.interval} · ${rule!.split(':').last} ${s.daysUnit}',
    'days' =>
      rule!
          .split(':')
          .last
          .split('')
          .map((d) => days[int.parse(d) % 7])
          .join(' · '),
    _ => s.repeatTask,
  };
}

Future<String?> pickRepeat(BuildContext context, String? current) async {
  final s = context.words;
  final rule = await choose(context, s.repeatTask, [
    (value: '', label: s.noRepeat),
    for (final key in ['daily', 'weekdays', 'weekly', 'monthly', 'yearly'])
      (value: key, label: repeatLabel(context, key)),
    (value: 'days', label: s.chosenDays),
    (value: 'interval', label: s.everyDays),
  ]);
  if (!context.mounted || (rule != 'days' && rule != 'interval')) return rule;
  final chosen = <int>{
    if (current?.startsWith('days:') ?? false)
      ...current!.split(':').last.split('').map(int.parse),
  };
  int? count = current?.startsWith('interval:') == true
      ? int.parse(current!.split(':').last)
      : null;
  final names = s.dayNames.split(',');
  return showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final valid = rule == 'days'
            ? chosen.isNotEmpty
            : count != null && count! >= 1 && count! <= 365;
        return SvoiDoDesign.dialog(
          hasInput: rule == 'interval',
          title: Text(rule == 'days' ? s.chosenDays : s.everyDays),
          content: rule == 'days'
              ? Wrap(
                  spacing: SvoiDoDesign.compactGap,
                  runSpacing: SvoiDoDesign.compactGap,
                  children: [
                    for (var i = 1; i <= 7; i++)
                      FilterChip(
                        label: Text(names[i % 7]),
                        selected: chosen.contains(i),
                        onSelected: (v) => update(() {
                          if (v) {
                            chosen.add(i);
                          } else {
                            chosen.remove(i);
                          }
                        }),
                      ),
                  ],
                )
              : TextFormField(
                  initialValue: count?.toString(),
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.daysCount),
                  onChanged: (v) => update(() => count = int.tryParse(v)),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: valid
                  ? () => Navigator.pop(
                      context,
                      rule == 'days'
                          ? 'days:${(chosen.toList()..sort()).join()}'
                          : 'interval:$count',
                    )
                  : null,
              child: Text(s.save),
            ),
          ],
        );
      },
    ),
  );
}
