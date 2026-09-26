import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:song_guessor/core/widgets/animated_watermark.dart';

void main() {
  test('icons move the way the thing they show would', () {
    expect(motionForIcon(Icons.mic), WatermarkMotion.pulse);
    expect(motionForIcon(Icons.album_rounded), WatermarkMotion.spin);
    expect(motionForIcon(Icons.local_fire_department), WatermarkMotion.flicker);
    expect(motionForIcon(Icons.favorite_rounded), WatermarkMotion.beat);
    expect(motionForIcon(Icons.emoji_events_rounded), WatermarkMotion.shine);
    expect(motionForIcon(Icons.headphones), WatermarkMotion.bob); // default
  });

  testWidgets('every motion renders without errors', (tester) async {
    const icons = [
      Icons.mic, Icons.album_rounded, Icons.bolt, Icons.favorite_rounded,
      Icons.star_rounded, Icons.graphic_eq_rounded, Icons.link, Icons.headphones,
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(children: [for (final i in icons) AnimatedWatermark(icon: i, color: Colors.purple, size: 60)]),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1300));
    expect(tester.takeException(), isNull);
    expect(find.byType(AnimatedWatermark), findsNWidgets(icons.length));
  });
}
