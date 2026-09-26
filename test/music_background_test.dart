import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:song_guessor/core/widgets/music_background.dart';

void main() {
  for (final variant in MusicBackdrop.values) {
    testWidgets('$variant paints behind its child without errors', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MusicBackground(variant: variant, child: const Text('content'))),
        ),
      );
      await tester.pump(const Duration(seconds: 7));
      expect(find.text('content'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('stands still when animations are disabled', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(home: MusicBackground(variant: MusicBackdrop.home, child: SizedBox())),
      ),
    );
    // No repeating ticker left running, so the frame queue settles.
    await tester.pumpAndSettle();
  });
}
