import 'package:flutter_test/flutter_test.dart';
import 'package:svoido/features/tasks/schedule_picker.dart';

void main() {
  test('Imported dates outside the calendar open on a valid date', () {
    final today = DateTime(2026, 12, 13, 16),
        first = DateTime(1900),
        last = DateTime(2200, 12, 31);
    for (final value in [
      '1899-12-31',
      '2201-01-01',
      '9999-12-31T23:59',
      null,
    ]) {
      expect(pickerStart(value, today, first, last), today);
    }
    expect(pickerStart('1900-01-01', today, first, last), first);
    expect(
      pickerStart('2200-12-31T23:59', today, first, last),
      DateTime(2200, 12, 31, 23, 59),
    );
    expect(pickerStart('2026-12-13T15:00', today, today, last), today);
  });
}
