import 'dart:math';
import 'package:flutter/material.dart';

/// A richly animated background shared by splash, login & register screens.
///
/// Renders a slowly-rotating gradient with floating semi-transparent circles
/// (bokeh particles) that drift and pulse, giving the auth flow a cinematic,
/// premium feel.
class AnimatedAuthBackground extends StatefulWidget {
  const AnimatedAuthBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedAuthBackground> createState() => _AnimatedAuthBackgroundState();
}

class _AnimatedAuthBackgroundState extends State<AnimatedAuthBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();

    final rng = Random(42);
    _particles = List.generate(8, (i) {
      return _Particle(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 20 + rng.nextDouble() * 60,
        speed: 0.2 + rng.nextDouble() * 0.6,
        phase: rng.nextDouble() * pi * 2,
        color: i.isEven
            ? const Color(0xFF1ED760).withValues(alpha: 0.06 + rng.nextDouble() * 0.06)
            : const Color(0xFFB388FF).withValues(alpha: 0.05 + rng.nextDouble() * 0.05),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // ── Animated gradient ──
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(
                    -1 + sin(t * pi * 2) * 0.3,
                    -1 + cos(t * pi * 2) * 0.3,
                  ),
                  end: Alignment(
                    1 - sin(t * pi * 2 + 1) * 0.3,
                    1 - cos(t * pi * 2 + 1) * 0.3,
                  ),
                  colors: const [
                    Color(0xFF0B0B0F),
                    Color(0xFF1A0A2E),
                    Color(0xFF0D1B2A),
                    Color(0xFF0B0B0F),
                  ],
                  stops: const [0.0, 0.35, 0.7, 1.0],
                ),
              ),
              child: const SizedBox.expand(),
            );
          },
        ),

        // ── Floating particles ──
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _ParticlePainter(
                particles: _particles,
                progress: _controller.value,
              ),
              child: const SizedBox.expand(),
            );
          },
        ),

        // ── Vignette overlay ──
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.2,
              colors: [
                Colors.transparent,
                Colors.black.withValues(alpha: 0.4),
              ],
              stops: const [0.4, 1.0],
            ),
          ),
          child: const SizedBox.expand(),
        ),

        // ── Content ──
        widget.child,
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Internal models & painter
// ---------------------------------------------------------------------------

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
    required this.color,
  });

  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;
  final Color color;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.particles, required this.progress});

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = progress * pi * 2 * p.speed + p.phase;
      final dx = p.x * size.width + sin(t) * 30;
      final dy = p.y * size.height + cos(t * 0.7) * 25;
      final pulsedRadius = p.radius * (0.85 + 0.15 * sin(t * 1.5));
      final paint = Paint()
        ..color = p.color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25);
      canvas.drawCircle(Offset(dx, dy), pulsedRadius, paint);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.progress != progress;
}
