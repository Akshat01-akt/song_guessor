import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:song_guessor/features/home/presentation/time_of_day_header.dart';

void main() {
  test('periods match the website: 5–12, 12–17, 17–21, 21–5', () {
    expect(periodFor(4), DayPart.night);
    expect(periodFor(5), DayPart.morning);
    expect(periodFor(11), DayPart.morning);
    expect(periodFor(12), DayPart.afternoon);
    expect(periodFor(17), DayPart.evening);
    expect(periodFor(21), DayPart.night);
    expect(periodFor(0), DayPart.night);
  });

  for (final (hour, greeting) in [(8, 'Good morning,'), (14, 'Good afternoon,'), (19, 'Good evening,'), (23, 'Hey night owl,')]) {
    testWidgets('shows the $greeting scene at $hour:00', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TimeOfDayHeader(username: 'sam', clock: () => DateTime(2026, 9, 26, hour, 5)),
          ),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(greeting), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
