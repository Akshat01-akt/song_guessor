import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:song_guessor/app/theme/app_theme.dart';
import 'package:song_guessor/core/widgets/equalizer_bars.dart';
import 'package:song_guessor/core/widgets/quiz_type_card.dart';

void main() {
  Widget host({VoidCallback? onTap, bool reduceMotion = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 180, child: QuizTypeCard(icon: Icons.mic, title: 'Artist Quiz', onTap: onTap)),
        ),
      ),
    ),
  );

  testWidgets('shows equalizer while pressed and still fires onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(onTap: () => taps++));
    expect(find.byType(EqualizerBars), findsNothing);

    final gesture = await tester.startGesture(tester.getCenter(find.byType(QuizTypeCard)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EqualizerBars), findsOneWidget);

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 700));
    expect(taps, 1);
    expect(find.byType(EqualizerBars), findsNothing);
  });

  testWidgets('no press effects when reduced motion is on or the card is disabled', (tester) async {
    await tester.pumpWidget(host(onTap: () {}, reduceMotion: true));
    final g1 = await tester.startGesture(tester.getCenter(find.byType(QuizTypeCard)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EqualizerBars), findsNothing);
    await g1.up();

    await tester.pumpWidget(host());
    final g2 = await tester.startGesture(tester.getCenter(find.byType(QuizTypeCard)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(EqualizerBars), findsNothing);
    await g2.up();
  });
}
