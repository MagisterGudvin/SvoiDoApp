import 'package:svoido/features/tasks/task.dart';

const defaultTimes = [540, 840, 1080, 1320];

enum HintType { important, list, due, alarm, repeat }

typedef InputHint = ({HintType type, String value, int start, int end});

String cleanedTitle(String source, Iterable<InputHint> hints) {
  final ordered = hints.toList()..sort((a, b) => b.start.compareTo(a.start));
  for (final hint in ordered) {
    source = source.replaceRange(hint.start, hint.end, '');
  }
  return source.trim().replaceAll(RegExp(r' {2,}'), ' ');
}

const _week = [
  'понедельник',
  'вторник',
  'среду',
  'четверг',
  'пятницу',
  'субботу',
  'воскресенье',
];
const _short = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];
const _months = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];
const _rules = {
  'каждый день': 'daily',
  'ежедневно': 'daily',
  'по будням': 'weekdays',
  'по выходным': 'days:67',
  'через день': 'interval:2',
  'каждые три дня': 'interval:3',
  'каждый месяц': 'monthly',
  'каждый год': 'yearly',
  'каждые две недели': 'interval:14',
  'по понедельникам, средам и пятницам': 'days:135',
};
final _repeat = RegExp(
  '(?:${_rules.keys.join('|')}|каждый (?:понедельник|вторник|четверг)|каждого [0-9]{1,2} числа|в последний день месяца|(?:пн|вт|ср|чт|пт|сб|вс)(?: (?:пн|вт|ср|чт|пт|сб|вс)){1,6})',
);
final _day = RegExp(
  '(?:сегодня|завтра|послезавтра|на следующей неделе|в конце месяца|через (?:(?:три|[0-9]{1,2}) (?:дня|дней|недели|недель)|неделю|месяц)|во? (?:(?:следующую|следующий) )?(?:${_week.join('|')}|${_short.join('|')})|[0-9]{1,2} (?:${_months.join('|')})(?: следующего года)?|[0-9]{1,2}[.][0-9]{2}(?:[.][0-9]{4})?)',
);
final _clock = RegExp(
  r'(?:через (?:час|полчаса|полтора часа|\d{1,3} минут[уы]?)|в (?:полдень|полночь|\d{1,2}(?::\d{2})?(?: утра| вечера)?)|утром|вечером|после обеда|дн[её]м|ночью)',
);

List<InputHint> smartHints(
  String source,
  DateTime now,
  List<PersonalList> lists, {
  List<int> times = defaultTimes,
  bool completeLists = false,
}) {
  if (source.length > 1000) return [];
  final text = source.toLowerCase();
  if (text.length != source.length) return [];
  final result = <InputHint>[];
  Iterable<RegExpMatch> matches(RegExp pattern) => pattern
      .allMatches(text)
      .where(
        (m) =>
            (m.start == 0 || text[m.start - 1].trim().isEmpty) &&
            (m.end == text.length || text[m.end].trim().isEmpty),
      );
  void add(HintType type, String value, Match m) {
    result.add((type: type, value: value, start: m.start, end: m.end));
  }

  final prefix = RegExp(r'^\s*(?:!{1,2}|важно|срочно)\s+').firstMatch(text);
  if (prefix != null) add(HintType.important, '1', prefix);
  final tag = matches(RegExp(r'#[^\s#]+')).singleOrNull;
  if (tag != null) {
    final list = lists
        .where((l) => l.name.toLowerCase() == tag[0]!.substring(1))
        .singleOrNull;
    if (list != null) {
      add(HintType.list, list.id, tag);
    } else if (completeLists && tag.end == text.length) {
      final start = tag[0]!.substring(1);
      for (final match
          in lists
              .where((l) => l.name.toLowerCase().startsWith(start))
              .take(4)) {
        add(HintType.list, match.id, tag);
      }
    }
  }
  final today = DateTime(now.year, now.month, now.day);
  DateTime plus(int days) => DateTime(now.year, now.month, now.day + days);
  DateTime? date;
  final repeat = matches(_repeat).singleOrNull;
  final day = matches(_day).singleOrNull;
  if (repeat != null) {
    final phrase = repeat[0]!;
    var rule = _rules[phrase];
    if (rule == null && day == null) {
      if (phrase.startsWith('каждого') || phrase.startsWith('в последний')) {
        final n = phrase.startsWith('в последний')
            ? 31
            : int.parse(phrase.split(' ')[1]);
        if (n >= 1 && n <= 31) {
          rule = 'monthly:$n';
          final month = now.month + (now.day > n ? 1 : 0);
          date = DateTime(
            now.year,
            month,
            n.clamp(1, DateTime(now.year, month + 1, 0).day),
          );
        }
      } else {
        final days = phrase.startsWith('каждый')
            ? [_week.indexOf(phrase.split(' ').last) + 1]
            : (phrase
                  .split(' ')
                  .map((e) => _short.indexOf(e) + 1)
                  .toSet()
                  .toList()
                ..sort());
        rule = 'days:${days.join()}';
      }
    }
    if (rule != null) {
      if (day == null && (rule.startsWith('days:') || rule == 'weekdays')) {
        final allowed = rule == 'weekdays' ? '12345' : rule.split(':').last;
        date = List.generate(
          7,
          plus,
        ).firstWhere((d) => allowed.contains('${d.weekday}'));
      }
      add(HintType.repeat, rule, repeat);
    }
  }
  if (day != null) {
    final phrase = day[0]!;
    final parts = phrase.split(' ');
    date = switch (phrase) {
      'сегодня' => today,
      'завтра' => plus(1),
      'послезавтра' => plus(2),
      'на следующей неделе' => plus(8 - now.weekday),
      'через неделю' => plus(7),
      'в конце месяца' => DateTime(now.year, now.month + 1, 0),
      'через месяц' => DateTime(
        now.year,
        now.month + 1,
        now.day.clamp(1, DateTime(now.year, now.month + 2, 0).day),
      ),
      _ => null,
    };
    if (date == null) {
      if (parts.first == 'через') {
        final n = parts[1] == 'три' ? 3 : int.parse(parts[1]);
        if (n > 0) date = plus(n * (parts.last.startsWith('нед') ? 7 : 1));
      } else if (parts.first.startsWith('в')) {
        final wd =
            (_week.contains(parts.last) ? _week : _short).indexOf(parts.last) +
            1;
        date = plus(
          parts.length == 3
              ? 7 - now.weekday + wd
              : (wd - now.weekday + 6) % 7 + 1,
        );
      } else {
        final numbers = phrase.split('.');
        final n = int.parse(numbers.first.split(' ').first);
        final month = numbers.length > 1
            ? int.parse(numbers[1])
            : _months.indexOf(parts[1]) + 1;
        var year = numbers.length == 3 ? int.parse(numbers.last) : now.year;
        if (numbers.length != 3 &&
            (parts.length > 2 || DateTime(year, month, n).isBefore(today))) {
          year++;
        }
        final candidate = DateTime(year, month, n);
        if (candidate.day == n &&
            candidate.month == month &&
            year >= 1900 &&
            year <= 2200) {
          date = candidate;
        }
      }
    }
    if (date != null) add(HintType.due, calendarDay(date), day);
  }
  if (day == null && date != null && repeat != null) {
    // A repeat anchor belongs to the same selectable fragment.
    final r = result.removeLast();
    result.add((
      type: r.type,
      value: '${r.value}@${calendarDay(date)}',
      start: r.start,
      end: r.end,
    ));
  }
  final clock = matches(_clock).singleOrNull;
  if (clock != null && (day == null || date != null)) {
    final phrase = clock[0]!;
    DateTime? alarm;
    if (phrase.startsWith('через ')) {
      final minutes = switch (phrase) {
        'через час' => 60,
        'через полчаса' => 30,
        'через полтора часа' => 90,
        _ => int.parse(phrase.split(' ')[1]),
      };
      if (date == null && minutes > 0) {
        alarm = now.add(Duration(minutes: minutes));
      }
    } else {
      final time = phrase.split(' ').elementAtOrNull(1)?.split(':');
      final preset = switch (phrase) {
        'утром' => times[0],
        'после обеда' || 'днем' || 'днём' => times[1],
        'вечером' => times[2],
        'ночью' => times[3],
        'в полдень' => 720,
        'в полночь' => 0,
        _ => null,
      };
      var hour = preset != null ? preset ~/ 60 : int.parse(time!.first);
      if (phrase.endsWith('вечера') || phrase.endsWith('утра')) {
        if (hour < 1 || hour > 12) return result;
        hour = hour % 12 + (phrase.endsWith('вечера') ? 12 : 0);
      }
      final minute = preset != null
          ? preset % 60
          : time?.length == 2
          ? int.parse(time!.last)
          : 0;
      final base = date ?? today;
      final candidate = DateTime(base.year, base.month, base.day, hour, minute);
      if (candidate.hour == hour && candidate.minute == minute) {
        alarm = date == null && !candidate.isAfter(now)
            ? DateTime(base.year, base.month, base.day + 1, hour, minute)
            : candidate;
      }
    }
    if (alarm != null && alarm.isAfter(now)) {
      add(HintType.alarm, alarm.toIso8601String().substring(0, 16), clock);
    }
  }
  // Suppress intersecting phrases such as «в пн ср» to avoid deleting
  // a text span twice when the user confirms both interpretations.
  return result
      .where(
        (h) => !result.any(
          (other) =>
              h.type != other.type &&
              h.start < other.end &&
              other.start < h.end,
        ),
      )
      .toList();
}
