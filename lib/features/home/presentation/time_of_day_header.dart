import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../app/theme/theme.dart';

enum DayPart { morning, afternoon, evening, night }

/// Same boundaries as the website's TimeOfDayCard: 5–12, 12–17, 17–21, 21–5.
DayPart periodFor(int hour) {
  if (hour >= 5 && hour < 12) return DayPart.morning;
  if (hour >= 12 && hour < 17) return DayPart.afternoon;
  if (hour >= 17 && hour < 21) return DayPart.evening;
  return DayPart.night;
}

typedef _Scene = ({String greeting, String label, IconData icon, List<Color> sky, List<double> stops, List<Color> hills});

const _scenes = <DayPart, _Scene>{
  DayPart.morning: (
    greeting: 'Good morning',
    label: 'Morning',
    icon: Icons.wb_twilight_rounded,
    sky: [Color(0xFF6FA3D8), Color(0xFF9CC3E6), Color(0xFFF7C6A3), Color(0xFFFFB37D)],
    stops: [0, 0.4, 0.78, 1],
    hills: [Color(0xFF8FB58A), Color(0xFF6F9A6E)],
  ),
  DayPart.afternoon: (
    greeting: 'Good afternoon',
    label: 'Afternoon',
    icon: Icons.wb_sunny_rounded,
    sky: [Color(0xFF2F7FCF), Color(0xFF4F9EE0), Color(0xFF8FCAF2)],
    stops: [0, 0.45, 1],
    hills: [Color(0xFF79B06F), Color(0xFF5B9456)],
  ),
  DayPart.evening: (
    greeting: 'Good evening',
    label: 'Evening',
    icon: Icons.wb_twilight_rounded,
    sky: [Color(0xFF2C2352), Color(0xFF6B3A6E), Color(0xFFC85B62), Color(0xFFF39A55)],
    stops: [0, 0.4, 0.72, 1],
    hills: [Color(0xFF4A2C4F), Color(0xFF2F1D38)],
  ),
  DayPart.night: (
    greeting: 'Hey night owl',
    label: 'Night',
    icon: Icons.nightlight_round,
    sky: [Color(0xFF070B1F), Color(0xFF121A3D), Color(0xFF1F2C5A)],
    stops: [0, 0.55, 1],
    hills: [Color(0xFF141C3A), Color(0xFF0B1128)],
  ),
};

/// Home's greeting card. Its background is an animated sky for the time of
/// day — sunrise with birds, a bright midday sun with clouds, a sunset
/// behind hills, or a moonlit night with shooting stars — and it switches
/// on its own as the hour turns. [below] sits under the name (the streak).
class TimeOfDayHeader extends StatefulWidget {
  const TimeOfDayHeader({super.key, required this.username, this.below, this.clock = DateTime.now});

  final String username;
  final Widget? below;

  /// Where "now" comes from; tests pass a fixed time.
  final DateTime Function() clock;

  @override
  State<TimeOfDayHeader> createState() => _TimeOfDayHeaderState();
}

class _TimeOfDayHeaderState extends State<TimeOfDayHeader> with SingleTickerProviderStateMixin {
  // Every motion completes whole cycles per 24s loop, so the repeat is seamless.
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 24));
  late final Timer _clock;
  late DateTime _now = widget.clock();

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() => _now = widget.clock()));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _clock.cancel();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final period = periodFor(_now.hour);
    final scene = _scenes[period]!;
    final time = TimeOfDay.fromDateTime(_now).format(context);
    const shadow = [Shadow(color: Color(0x66000000), blurRadius: 10)];

    return ClipRRect(
      borderRadius: AppRadius.lgRadius,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              child: RepaintBoundary(
                key: ValueKey(period),
                child: AnimatedBuilder(
                  animation: _loop,
                  // AnimatedSwitcher lays children out loosely; fill the card explicitly.
                  builder: (context, _) => CustomPaint(
                    size: Size.infinite,
                    painter: _SkyPainter(period: period, scene: scene, t: _loop.value),
                  ),
                ),
              ),
            ),
          ),
          // Keeps the text readable over bright skies.
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0x4D000000), Color(0x14000000), Color(0x00000000)]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: AppRadius.fullRadius),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(scene.icon, size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Text('${scene.label} · $time', style: AppTypography.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${scene.greeting},',
                  style: AppTypography.bodyMedium.copyWith(color: Colors.white.withValues(alpha: 0.9), shadows: shadow),
                ),
                Wrap(
                  children: [
                    for (final (i, ch) in widget.username.characters.indexed)
                      Text(ch, style: AppTypography.headline.copyWith(color: Colors.white, shadows: shadow))
                          .animate()
                          .fadeIn(delay: (150 + i * 35).ms, duration: 250.ms)
                          .slideY(begin: -0.5, end: 0, delay: (150 + i * 35).ms, curve: Curves.easeOutBack),
                  ],
                ),
                if (widget.below != null) ...[const SizedBox(height: AppSpacing.xs), widget.below!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.period, required this.scene, required this.t});

  final DayPart period;
  final _Scene scene;

  /// 0..1 through the 24-second loop.
  final double t;

  static const _stars = [
    (0.08, 0.14, 0.0), (0.18, 0.34, 0.2), (0.27, 0.10, 0.4), (0.39, 0.24, 0.1), (0.47, 0.08, 0.3),
    (0.58, 0.30, 0.5), (0.66, 0.12, 0.15), (0.74, 0.40, 0.35), (0.83, 0.18, 0.25), (0.91, 0.32, 0.45),
    (0.13, 0.52, 0.55), (0.35, 0.46, 0.05),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: scene.sky,
          stops: scene.stops,
        ).createShader(rect),
    );

    if (period == DayPart.night || period == DayPart.evening) {
      final count = period == DayPart.night ? _stars.length : 5;
      for (final (x, y, phase) in _stars.take(count)) {
        final glow = (sin((t * 8 + phase) * pi * 2) + 1) / 2;
        canvas.drawCircle(
          Offset(x * size.width, y * size.height),
          1 + glow * 1.2,
          Paint()..color = Colors.white.withValues(alpha: 0.3 + glow * 0.7),
        );
      }
    }

    switch (period) {
      case DayPart.night:
        _moon(canvas, size);
        _shootingStar(canvas, size, (t * 3) % 1.0, const Offset(0.2, 0.12));
        _shootingStar(canvas, size, (t * 3 + 0.5) % 1.0, const Offset(0.45, 0.25));
      case DayPart.morning:
        // Sun bobbing just above the hills, as if rising.
        _sun(canvas, Offset(size.width * 0.8, size.height * 0.72 - sin(t * pi * 2 * 2) * 8), 30, const [
          Color(0xFFFFF7D6),
          Color(0xFFFFD66B),
          Color(0xFFFFB347),
        ]);
      case DayPart.afternoon:
        final pulse = 1 + 0.06 * sin(t * pi * 2 * 5);
        _sun(canvas, Offset(size.width * 0.86, size.height * 0.3), 30 * pulse, const [
          Color(0xFFFFF7D6),
          Color(0xFFFFD66B),
          Color(0xFFFFB347),
        ]);
      case DayPart.evening:
        _sun(canvas, Offset(size.width * 0.74, size.height * 0.86 + sin(t * pi * 2 * 2) * 6), 42, const [
          Color(0xFFFFE0B0),
          Color(0xFFFF9A55),
          Color(0xFFE8584F),
        ]);
    }

    if (period != DayPart.night) {
      final speed = period == DayPart.afternoon ? 2 : 1;
      _cloud(canvas, size, (t * speed) % 1.0, size.height * 0.2, 1);
      _cloud(canvas, size, (t * speed + 0.55) % 1.0, size.height * 0.42, 0.6);
    }
    if (period == DayPart.morning) {
      for (var i = 0; i < 3; i++) {
        _bird(canvas, size, (t * 2 + i * 0.08) % 1.0, size.height * (0.2 + i * 0.07), 8 - i * 1.5);
      }
    }

    _hills(canvas, size);
  }

  void _sun(Canvas canvas, Offset c, double r, List<Color> colors) {
    canvas.drawCircle(
      c,
      r * 3,
      Paint()
        ..shader = RadialGradient(
          colors: [colors[1].withValues(alpha: 0.45), colors[2].withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 3)),
    );
    // Rays turning slowly.
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * pi * 2);
    final ray = Paint()
      ..color = colors[0].withValues(alpha: 0.35)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * pi * 2;
      canvas.drawLine(Offset(cos(a), sin(a)) * r * 1.3, Offset(cos(a), sin(a)) * r * 1.9, ray);
    }
    canvas.restore();
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(colors: colors, stops: const [0.35, 0.6, 1]).createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  void _moon(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.84, size.height * 0.3);
    const r = 22.0;
    final glow = 0.45 + 0.2 * sin(t * pi * 2 * 4);
    canvas.drawCircle(
      c,
      r * 3,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFFFDF1C7).withValues(alpha: glow * 0.5), const Color(0x00FDF1C7)],
        ).createShader(Rect.fromCircle(center: c, radius: r * 3)),
    );
    // Crescent: the moon disc minus an offset disc.
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(Rect.fromCircle(center: c + const Offset(-10, -6), radius: r * 0.95)),
    );
    canvas.drawPath(crescent, Paint()..color = const Color(0xFFFDF1C7));
  }

  void _shootingStar(Canvas canvas, Size size, double p, Offset start) {
    // Streaks across during a short window of its cycle, invisible otherwise.
    if (p < 0.8) return;
    final q = (p - 0.8) / 0.2;
    final head = Offset(start.dx * size.width + q * size.width * 0.35, start.dy * size.height + q * size.height * 0.35);
    final tail = head - const Offset(60, 22);
    canvas.drawLine(
      tail,
      head,
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 1 - q)],
        ).createShader(Rect.fromPoints(tail, head)),
    );
  }

  void _cloud(Canvas canvas, Size size, double p, double y, double scale) {
    final x = -120 + p * (size.width + 240);
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.75 * scale + 0.1);
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 100, 26), const Radius.circular(13)), paint);
    canvas.drawCircle(const Offset(34, 0), 18, paint);
    canvas.drawCircle(const Offset(62, 4), 14, paint);
    canvas.restore();
  }

  void _bird(Canvas canvas, Size size, double p, double y, double w) {
    final x = -30 + p * (size.width + 60);
    final flap = sin(t * pi * 2 * 40) * w * 0.35;
    final path = Path()
      ..moveTo(x - w, y - flap * 0.3)
      ..quadraticBezierTo(x - w / 2, y - w / 2 - flap, x, y)
      ..quadraticBezierTo(x + w / 2, y - w / 2 - flap, x + w, y - flap * 0.3);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF2B3A4A),
    );
  }

  void _hills(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final back = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.15, h * 0.6, w * 0.33, h * 0.74)
      ..quadraticBezierTo(w * 0.5, h * 0.84, w * 0.66, h * 0.72)
      ..quadraticBezierTo(w * 0.83, h * 0.62, w, h * 0.7)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final front = Path()
      ..moveTo(0, h * 0.9)
      ..quadraticBezierTo(w * 0.25, h * 0.76, w * 0.48, h * 0.88)
      ..quadraticBezierTo(w * 0.75, h * 0.98, w, h * 0.85)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(back, Paint()..color = scene.hills[0]);
    canvas.drawPath(front, Paint()..color = scene.hills[1]);
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t || old.period != period;
}
