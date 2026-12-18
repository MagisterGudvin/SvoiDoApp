import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/features/tasks/smart_input.dart';
import 'package:svoido/features/tasks/task.dart';

void main() {
  final now = DateTime(2028, 1, 31, 12, 30);
  const lists = <PersonalList>[
    (id: '1', name: 'Дом', symbol: '', groupId: null),
  ];
  test('Day parts use the selected minutes without changing noon', () {
    const times = [470, 795, 1065, 1380];
    for (final e in {
      'утром': '07:50',
      'днём': '13:15',
      'вечером': '17:45',
      'ночью': '23:00',
      'в полдень': '12:00',
    }.entries) {
      final hints = smartHints(
        'Дело завтра ${e.key}',
        now,
        lists,
        times: times,
      );
      expect(
        hints.singleWhere((h) => h.type == HintType.alarm).value,
        '2028-02-01T${e.value}',
      );
    }
  });
  test('Partial list names require selection and never create a new list', () {
    const value = 'Хлеб #до';
    expect(smartHints(value, now, lists), isEmpty);
    final hints = smartHints(value, now, lists, completeLists: true);
    expect(hints.single.value, '1');
    expect(cleanedTitle(value, hints), 'Хлеб');
    expect(smartHints('Хлеб #чужой', now, lists, completeLists: true), isEmpty);
  });
  test('Only confirmed tokens leave the title', () {
    const source = '! Купить молоко ЗАВТРА в 18 #дом';
    final hints = smartHints(source, now, lists);
    expect(
      hints.map((h) => h.value),
      unorderedEquals(['1', '1', '2028-02-01', '2028-02-01T18:00']),
    );
    expect(cleanedTitle(source, hints), 'Купить молоко');
    expect(
      cleanedTitle(source, hints.where((h) => h.type == HintType.list)),
      '! Купить молоко ЗАВТРА в 18',
    );
  });
  for (final entry in {
    'через месяц': '2028-02-29',
    'через три дня': '2028-02-03',
    'послезавтра': '2028-02-02',
    'в следующую пятницу': '2028-02-11',
    'в пятницу': '2028-02-04',
    'на следующей неделе': '2028-02-07',
    '15 января': '2029-01-15',
    '20.05.2027': '2027-05-20',
    '1 сентября следующего года': '2029-09-01',
    'через час': '2028-01-31T13:30',
    'через полтора часа': '2028-01-31T14:00',
    'в 7 вечера': '2028-01-31T19:00',
    'в полночь': '2028-02-01T00:00',
    'каждого 15 числа': 'monthly:15@2028-02-15',
    'пн ср пт': 'days:135@2028-01-31',
    'по выходным': 'days:67@2028-02-05',
    'через день': 'interval:2',
    'ежедневно': 'daily',
    'по будням': 'weekdays@2028-01-31',
  }.entries) {
    test(
      entry.key,
      () => expect(
        smartHints('Дело ${entry.key}', now, lists).single.value,
        entry.value,
      ),
    );
  }
  for (final bad in [
    '31.02.2028',
    'в 25:30',
    'в 18:70',
    'завтра послезавтра',
    'незавтра',
    '#новый',
    'в 12:99',
    'каждого 32 числа',
    'в 99',
    '1.22',
  ]) {
    test('Ignore $bad', () => expect(smartHints(bad, now, lists), isEmpty));
  }
}
