import 'dart:math';
import 'package:flutter/material.dart';

/// How a watermark icon moves — matched to what the icon shows. Same set as
/// the website's Watermark (website/src/components/ui/watermark.tsx).
enum WatermarkMotion { pulse, bob, spin, flicker, beat, shine, rise, swing }

// Mics send out sound rings, records spin, flames flicker, hearts beat,
// trophies shine. Anything unlisted floats gently.
final Map<int, WatermarkMotion> _motions = {
  for (final i in [Icons.mic, Icons.mic_external_on_rounded, Icons.radio_rounded, Icons.track_changes])
    i.codePoint: WatermarkMotion.pulse,
  for (final i in [Icons.album_rounded, Icons.fast_rewind_rounded]) i.codePoint: WatermarkMotion.spin,
  for (final i in [Icons.local_fire_department, Icons.bolt, Icons.bolt_rounded]) i.codePoint: WatermarkMotion.flicker,
  for (final i in [Icons.favorite_rounded, Icons.check_circle_outline]) i.codePoint: WatermarkMotion.beat,
  for (final i in [
    Icons.emoji_events_rounded,
    Icons.military_tech_rounded,
    Icons.workspace_premium_rounded,
    Icons.diamond_rounded,
    Icons.star_rounded,
    Icons.stars_rounded,
  ])
    i.codePoint: WatermarkMotion.shine,
  for (final i in [Icons.graphic_eq_rounded, Icons.piano_rounded, Icons.stairs_rounded])
    i.codePoint: WatermarkMotion.rise,
  for (final i in [
    Icons.link,
    Icons.calendar_today_outlined,
    Icons.today_rounded,
    Icons.movie_rounded,
    Icons.lyrics_rounded,
    Icons.sports_mma_rounded,
    Icons.shuffle_rounded,
  ])
    i.codePoint: WatermarkMotion.swing,
};

WatermarkMotion motionForIcon(IconData icon) => _motions[icon.codePoint] ?? WatermarkMotion.bob;

/// Large faint icon for a container's corner, animated to match its meaning.
/// Put it in a clipped Stack behind the content (e.g. `Positioned`).
class AnimatedWatermark extends StatefulWidget {
  const AnimatedWatermark({super.key, required this.icon, required this.color, this.size = 110, this.opacity = 0.08});

  final IconData icon;
  final Color color;
  final double size;
  final double opacity;

  @override
  State<AnimatedWatermark> createState() => _AnimatedWatermarkState();
}

class _AnimatedWatermarkState extends State<AnimatedWatermark> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this, duration: _duration);

  Duration get _duration => switch (motionForIcon(widget.icon)) {
    WatermarkMotion.spin => const Duration(seconds: 9),
    WatermarkMotion.flicker => const Duration(milliseconds: 1600),
    WatermarkMotion.beat => const Duration(milliseconds: 1400),
    WatermarkMotion.rise => const Duration(milliseconds: 1800),
    WatermarkMotion.pulse => const Duration(milliseconds: 2600),
    WatermarkMotion.swing => const Duration(milliseconds: 3200),
    WatermarkMotion.shine => const Duration(seconds: 3),
    WatermarkMotion.bob => const Duration(seconds: 5),
  };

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
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = motionForIcon(widget.icon);
    final color = widget.color.withValues(alpha: widget.opacity);
    final icon = Icon(widget.icon, size: widget.size, color: color);

    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox.square(
            dimension: widget.size,
            child: AnimatedBuilder(
              animation: _loop,
              builder: (context, child) {
                final t = _loop.value;
                final wave = sin(t * pi * 2);
                final moved = switch (motion) {
                  WatermarkMotion.bob => Transform.translate(
                    offset: Offset(0, -5 * (wave + 1)),
                    child: Transform.rotate(angle: 0.1 * wave, child: child),
                  ),
                  WatermarkMotion.spin => Transform.rotate(angle: t * pi * 2, child: child),
                  WatermarkMotion.flicker => Transform(
                    alignment: const Alignment(0, 0.8),
                    transform: Matrix4.diagonal3Values(1 + 0.04 * sin(t * pi * 6), 1 + 0.07 * sin(t * pi * 4 + 1), 1)
                      ..setEntry(0, 1, 0.05 * sin(t * pi * 2)),
                    child: child,
                  ),
                  WatermarkMotion.beat => Transform.scale(scale: _beat(t), child: child),
                  WatermarkMotion.rise => Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.diagonal3Values(1, 0.94 + 0.12 * (wave + 1) / 2, 1),
                    child: child,
                  ),
                  WatermarkMotion.swing => Transform.rotate(
                    alignment: Alignment.topCenter,
                    angle: 0.17 * wave,
                    child: child,
                  ),
                  WatermarkMotion.shine || WatermarkMotion.pulse => Transform.rotate(angle: 0.06 * wave, child: child),
                };
                if (motion != WatermarkMotion.pulse && motion != WatermarkMotion.shine) return moved;
                return CustomPaint(
                  foregroundPainter: motion == WatermarkMotion.pulse
                      ? _RingsPainter(t: t, color: widget.color.withValues(alpha: widget.opacity * 1.6))
                      : _SparklePainter(t: t, color: widget.color.withValues(alpha: min(1, widget.opacity * 4))),
                  child: moved,
                );
              },
              child: icon,
            ),
          ),
        ),
      ),
    );
  }

  /// Double heartbeat at the start of each loop, then rest.
  static double _beat(double t) {
    if (t < 0.1) return 1 + 0.14 * sin(t / 0.1 * pi);
    if (t < 0.2) return 1 - 0.02 * sin((t - 0.1) / 0.1 * pi);
    if (t < 0.32) return 1 + 0.1 * sin((t - 0.2) / 0.12 * pi);
    return 1;
  }
}

/// Two sound rings expanding out of the icon, half a loop apart.
class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (final shift in const [0.0, 0.5]) {
      final p = (t + shift) % 1.0;
      canvas.drawCircle(
        center,
        size.width * (0.3 + 0.5 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: color.a * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t || old.color != color;
}

/// Three four-point sparkles twinkling in turn around the icon.
class _SparklePainter extends CustomPainter {
  _SparklePainter({required this.t, required this.color});

  final double t;
  final Color color;

  static const _spots = [Offset(0.18, 0.1), Offset(0.85, 0.25), Offset(0.12, 0.72)];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (i, spot) in _spots.indexed) {
      final p = (t + i / 3) % 1.0;
      final s = sin(p * pi) * size.width * 0.06;
      if (s <= 0) continue;
      final c = Offset(spot.dx * size.width, spot.dy * size.height);
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: color.a * sin(p * pi)));
    }
  }

  @override
  bool shouldRepaint(_SparklePainter old) => old.t != t || old.color != color;
}
