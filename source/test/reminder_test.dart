import 'package:flutter_test/flutter_test.dart';

import 'package:environmental_challenges/services/reminders.dart';

void main() {
  test('the reminder fires at 9 in the morning of the chosen day', () {
    final at = reminderTimeFor(DateTime(2026, 12, 27, 18, 30), DateTime(2026, 12, 25, 12));
    expect(at, DateTime(2026, 12, 27, 9));
  });

  test('a day that has already gone by gets no reminder instead of an instant one', () {
    expect(reminderTimeFor(DateTime(2026, 12, 24), DateTime(2026, 12, 25, 12)), isNull);
    // the same day, but after 9 in the morning: too late for a morning reminder
    expect(reminderTimeFor(DateTime(2026, 12, 25), DateTime(2026, 12, 25, 12)), isNull);
    // the same day before 9: still useful
    expect(reminderTimeFor(DateTime(2026, 12, 25), DateTime(2026, 12, 25, 7)), DateTime(2026, 12, 25, 9));
  });
}
