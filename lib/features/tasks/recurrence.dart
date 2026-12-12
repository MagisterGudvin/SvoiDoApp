import 'package:svoido/features/tasks/task.dart';
import 'package:uuid/uuid.dart';

String successorId(String parent) =>
    const Uuid().v5('8baab607-8db5-456a-b644-5e1b49150198', parent);

// Use UTC for calendar arithmetic only. Alarm times remain local wall times.
DateTime _date(String day) =>
    DateTime.parse('${day.substring(0, 10)}T00:00:00Z');

TaskDraft nextOccurrence(TaskDraft task, DateTime completed) {
  final today = _date(calendarDay(completed));
  final base = _date(task.dueDay ?? task.reminder ?? calendarDay(today));
  final rule = task.recurrence!;
  final parts = rule.split(':');
  var next = base;
  var nextRule = rule;
  switch (parts.first) {
    case 'monthly':
    case 'yearly':
      final anchor = parts.length == 2 ? int.parse(parts.last) : base.day;
      nextRule = '${parts.first}:$anchor';
      final months = parts.first == 'yearly' ? 12 : 1;
      var month = base.month;
      do {
        month += months;
        final last = DateTime.utc(base.year, month + 1, 0).day;
        next = DateTime.utc(base.year, month, anchor > last ? last : anchor);
      } while (!next.isAfter(today));
    case 'weekdays':
    case 'days':
      final days = parts.first == 'weekdays' ? '12345' : parts.last;
      if (!RegExp(r'^[1-7]+$').hasMatch(days)) {
        throw const FormatException('weekdays');
      }
      if (next.isBefore(today)) next = today;
      do {
        next = next.add(const Duration(days: 1));
      } while (!days.contains(next.weekday.toString()));
    default:
      final interval = switch (parts.first) {
        'daily' => 1,
        'weekly' => 7,
        'interval' => int.parse(parts.last),
        _ => throw const FormatException('recurrence'),
      };
      if (interval < 1 || interval > 365) {
        throw const FormatException('interval');
      }
      final periods = today.isBefore(base)
          ? 1
          : today.difference(base).inDays ~/ interval + 1;
      next = base.add(Duration(days: periods * interval));
  }
  String? reminder;
  if (task.reminder case final time?) {
    final shifted = next.add(_date(time).difference(base));
    reminder = '${calendarDay(shifted)}${time.substring(10)}';
    if (!DateTime.parse(reminder).isAfter(completed)) {
      reminder = '${calendarDay(next)}${time.substring(10)}';
    }
  }
  return TaskDraft(
    title: task.title,
    note: task.note,
    listId: task.listId,
    important: task.important,
    dueDay: task.dueDay == null && reminder != null ? null : calendarDay(next),
    reminder: reminder,
    recurrence: nextRule,
  );
}
