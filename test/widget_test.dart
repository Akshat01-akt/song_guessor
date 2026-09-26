import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:song_guessor/core/providers/core_providers.dart';
import 'package:song_guessor/main.dart';

void main() {
  testWidgets('App boots and shows the logo', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SongGuessorApp(),
      ),
    );
    // The splash screen's entrance animations use staggered delays
    // (flutter_animate's `Future.delayed`, which can't be cancelled, only
    // waited out) — advance past all of them before asserting, otherwise
    // the test fails on a "pending timer" that isn't actually a bug.
    await tester.pump(const Duration(milliseconds: 500));

    // The splash shows the Songzy logo (the name is part of the artwork).
    expect(find.byWidgetPredicate((w) => w is Image && w.semanticLabel == 'Songzy'), findsOneWidget);

    // EqualizerBars' AnimationController repeats forever — unmount the tree
    // so it disposes (cancelling its ticker) before the test ends.
    await tester.pumpWidget(const SizedBox());
  });
}
