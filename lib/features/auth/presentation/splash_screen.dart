import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/animated_auth_background.dart';
import '../../../core/widgets/equalizer_bars.dart';

/// Shown while [authNotifierProvider]'s initial session-restore check is in
/// flight. The router's redirect (app/router/app_router.dart) sends the
/// user on to /login or /home the moment that resolves — this screen never
/// navigates itself.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const double _logoSize = 168;

  late final AnimationController _pulseController;
  late final AnimationController _fx = AnimationController(vsync: this, duration: const Duration(seconds: 12));

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _fx.stop();
    } else if (!_fx.isAnimating) {
      _fx.repeat();
    }
  }

  @override
  void dispose() {
    _fx.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedAuthBackground(
        child: Stack(
          children: [
            // Light rays, neon rings and orbiting sparkles around the logo.
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _fx,
                  builder: (context, _) => CustomPaint(painter: _SplashFxPainter(t: _fx.value, logoSize: _logoSize)),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Logo: pops in, then breathes with a neon glow ──
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final v = _pulseController.value;
                      return Transform.scale(
                        scale: 1.0 + v * 0.03,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(_logoSize * 0.22),
                            boxShadow: [
                              BoxShadow(color: _neonPurple.withValues(alpha: 0.25 + v * 0.2), blurRadius: 50, spreadRadius: 4),
                              BoxShadow(color: _neonOrange.withValues(alpha: 0.10 + v * 0.12), blurRadius: 90, spreadRadius: 10),
                            ],
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(_logoSize * 0.22),
                      child: Image.asset(
                        'assets/logo/logo_splash.png',
                        width: _logoSize,
                        height: _logoSize,
                        semanticLabel: AppConstants.appName,
                      ),
                    ),
                  )
                      .animate()
                      .scaleXY(begin: 0.4, end: 1.0, duration: 700.ms, curve: Curves.easeOutBack)
                      .fadeIn(duration: 400.ms)
                      .then(delay: 200.ms)
                      .shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.35)),

                  const SizedBox(height: AppSpacing.xxl),

                  // ── Tagline (the logo already carries the name) ──
                  Text(
                    'Guess the beat. Own the streak.',
                    style: AppTypography.bodyLarge.copyWith(
                      color: Colors.white.withValues(alpha: 0.7),
                      letterSpacing: 0.5,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 500.ms)
                      .slideY(begin: 0.3, end: 0),

                  const SizedBox(height: AppSpacing.xxl),

                  // ── Equalizer loading indicator, grouped in a soft glass pill ──
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: AppRadius.fullRadius,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: const EqualizerBars(barCount: 5, height: 28, color: _neonPurple),
                  )
                      .animate()
                      .fadeIn(delay: 900.ms, duration: 400.ms)
                      .scaleXY(begin: 0.8, end: 1.0, delay: 900.ms, duration: 400.ms),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The logo's own neon colours, used only on the splash so the glow matches it.
const _neonPurple = Color(0xFF9B5CFF);
const _neonOrange = Color(0xFFFF8A3D);

/// Slowly turning light rays behind the logo, two neon sonar rings pulsing
/// out of it and sparkles orbiting it. [logoSize] keeps the rings sized to
/// the logo, which sits a little above the screen centre.
class _SplashFxPainter extends CustomPainter {
  _SplashFxPainter({required this.t, required this.logoSize});

  /// 0..1 through a 12-second loop.
  final double t;
  final double logoSize;

  @override
  void paint(Canvas canvas, Size size) {
    // The logo is the top of a centred column (logo + tagline + loader).
    final center = Offset(size.width / 2, size.height / 2 - 70);
    final reach = size.longestSide * 0.7;

    // Rays: a sweep gradient of soft spokes, one turn per loop.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * pi * 2);
    final rays = <Color>[];
    final stops = <double>[];
    const spokes = 12;
    for (var i = 0; i < spokes; i++) {
      final c = (i.isEven ? _neonPurple : _neonOrange);
      rays.addAll([c.withValues(alpha: 0), c.withValues(alpha: 0.10), c.withValues(alpha: 0)]);
      stops.addAll([i / spokes, (i + 0.5) / spokes, (i + 1) / spokes]);
    }
    // Spokes fade out with distance: draw them in a layer, then mask it
    // with a radial gradient.
    final bounds = Rect.fromCircle(center: Offset.zero, radius: reach);
    canvas.saveLayer(bounds, Paint());
    canvas.drawCircle(Offset.zero, reach, Paint()..shader = SweepGradient(colors: rays, stops: stops).createShader(bounds));
    canvas.drawCircle(
      Offset.zero,
      reach,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = RadialGradient(
          colors: [Colors.white, Colors.white.withValues(alpha: 0)],
          stops: const [0.15, 1],
        ).createShader(bounds),
    );
    canvas.restore();
    canvas.restore();

    // Neon sonar rings, four pulses per loop, alternating colours.
    for (final (i, shift) in const [0.0, 0.5].indexed) {
      final p = (t * 4 + shift) % 1.0;
      final r = logoSize * 0.55 + p * logoSize * 0.9;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * (1 - p) + 0.5
          ..color = (i == 0 ? _neonPurple : _neonOrange).withValues(alpha: 0.5 * (1 - p)),
      );
    }

    // Sparkles orbiting on a tilted ellipse, twinkling as they go.
    const count = 7;
    for (var i = 0; i < count; i++) {
      final a = t * pi * 2 * 2 + i / count * pi * 2;
      final pos = center + Offset(cos(a) * logoSize * 0.95, sin(a) * logoSize * 0.45);
      final twinkle = (sin(t * pi * 2 * 6 + i * 1.9) + 1) / 2;
      final s = 2.5 + twinkle * 3.5;
      final path = Path()
        ..moveTo(pos.dx, pos.dy - s)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx + s, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy + s)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx - s, pos.dy)
        ..quadraticBezierTo(pos.dx, pos.dy, pos.dx, pos.dy - s);
      canvas.drawPath(
        path,
        Paint()..color = (i.isEven ? Colors.white : _neonOrange).withValues(alpha: 0.35 + twinkle * 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_SplashFxPainter old) => old.t != t;
}
