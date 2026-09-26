import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Mixin for the looping decorations below: repeats [loop] unless the system
/// asks to reduce motion.
mixin _Looping<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController loop = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      loop.stop();
    } else if (!loop.isAnimating) {
      loop.repeat();
    }
  }

  @override
  void dispose() {
    loop.dispose();
    super.dispose();
  }
}

/// The "record player" background shared by Home's Quick Play card and the
/// Profile name card (the website's VinylStage): a record spinning half off
/// the right edge, a light sweep and an equalizer strip along the bottom.
/// Fill a clipped Stack with it, behind the content.
class VinylStage extends StatefulWidget {
  const VinylStage({super.key, this.labelColor = AppColors.streakFlame, this.barColor = Colors.black});

  final Color labelColor;
  final Color barColor;

  @override
  State<VinylStage> createState() => _VinylStageState();
}

class _VinylStageState extends State<VinylStage> with SingleTickerProviderStateMixin, _Looping {
  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: loop,
          builder: (context, _) => CustomPaint(
            painter: _VinylPainter(t: loop.value, labelColor: widget.labelColor, barColor: widget.barColor),
          ),
        ),
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  _VinylPainter({required this.t, required this.labelColor, required this.barColor});

  /// 0..1 through the 6-second loop; every motion completes whole cycles.
  final double t;
  final Color labelColor;
  final Color barColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Record, half off the right edge, one turn per loop.
    final radius = size.height * 0.62;
    final center = Offset(size.width + radius * 0.18, size.height * 0.48);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * pi * 2);
    canvas.drawCircle(Offset.zero, radius, Paint()..color = const Color(0xFF1E1F22));
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.06);
    for (var r = radius * 0.4; r < radius - 3; r += 4) {
      canvas.drawCircle(Offset.zero, r, groove);
    }
    // Light catching the grooves makes the turning visible.
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.72),
      -0.4,
      0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.5
        ..color = Colors.white.withValues(alpha: 0.05),
    );
    canvas.drawCircle(Offset.zero, radius * 0.32, Paint()..color = labelColor);
    canvas.drawCircle(Offset(radius * 0.16, 0), radius * 0.05, Paint()..color = Colors.white.withValues(alpha: 0.35));
    canvas.drawCircle(Offset.zero, radius * 0.05, Paint()..color = const Color(0xFF1E1F22));
    canvas.restore();

    // Light sweep crosses the card during the first part of each loop.
    final sweep = Curves.easeInOut.transform((t / 0.45).clamp(0.0, 1.0));
    final x = -size.width * 0.5 + sweep * size.width * 2;
    final band = Rect.fromLTWH(x - size.width * 0.25, 0, size.width * 0.5, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
          transform: const GradientRotation(0.3),
        ).createShader(band),
    );

    // Equalizer strip along the bottom.
    const count = 36;
    final gap = size.width / count;
    for (var i = 0; i < count; i++) {
      final beat = (sin(t * pi * 2 * (4 + i % 3) + i * 1.7) + 1) / 2;
      final h = 6 + 16 * beat;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * gap + gap * 0.35, size.height - h, gap * 0.3, h),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2),
        ),
        Paint()..color = barColor.withValues(alpha: 0.14),
      );
    }
  }

  @override
  bool shouldRepaint(_VinylPainter old) => old.t != t || old.labelColor != labelColor || old.barColor != barColor;
}

/// Two sonar rings pulsing out of [child] with notes floating up from it.
/// [circle] rings suit an avatar; otherwise they follow a pill's shape.
class SonarNotes extends StatefulWidget {
  const SonarNotes({super.key, required this.child, required this.color, this.circle = false});

  final Widget child;
  final Color color;
  final bool circle;

  @override
  State<SonarNotes> createState() => _SonarNotesState();
}

class _SonarNotesState extends State<SonarNotes> with SingleTickerProviderStateMixin, _Looping {
  static const _notes = [Icons.music_note_rounded, Icons.audiotrack_rounded, Icons.music_note_rounded];

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return AnimatedBuilder(
      animation: loop,
      builder: (context, child) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final shift in const [0.0, 0.5])
              Positioned.fill(
                child: Builder(
                  builder: (context) {
                    // Two pulses per loop, the second ring half a pulse behind.
                    final p = (loop.value * 2 + shift) % 1.0;
                    return Transform.scale(
                      scaleX: 1 + p * (widget.circle ? 0.7 : 0.35),
                      scaleY: 1 + p * (widget.circle ? 0.7 : 0.9),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
                          borderRadius: widget.circle ? null : BorderRadius.circular(999),
                          border: Border.all(color: color.withValues(alpha: 0.5 * (1 - p)), width: 2),
                        ),
                      ),
                    );
                  },
                ),
              ),
            for (final (i, icon) in _notes.indexed)
              Builder(
                builder: (context) {
                  final p = (loop.value * 2 + i / 3) % 1.0;
                  return Positioned(
                    left: 12 + i * 20 + sin(p * pi * 2) * 6,
                    top: -8 - p * 46,
                    child: Opacity(
                      opacity: (p < 0.2 ? p / 0.2 : 1 - (p - 0.2) / 0.8) * 0.8,
                      child: Transform.rotate(
                        angle: p * 0.5,
                        child: Icon(icon, size: 14 + p * 4, color: color.withValues(alpha: 0.75)),
                      ),
                    ),
                  );
                },
              ),
            child!,
          ],
        );
      },
      child: widget.child,
    );
  }
}
