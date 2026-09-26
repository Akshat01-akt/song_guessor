import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import 'music_background.dart';

/// Calm animated backdrop shared by the splash, login, register and
/// forgot-password screens: warm charcoal with a few large, heavily blurred
/// glows that drift slowly. The auth screens are designed dark (white
/// text on glass), so the subtree always gets the dark theme — fields and
/// buttons stay consistent whichever mode the rest of the app is in.
class AnimatedAuthBackground extends StatefulWidget {
  const AnimatedAuthBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AnimatedAuthBackground> createState() => _AnimatedAuthBackgroundState();
}

class _AnimatedAuthBackgroundState extends State<AnimatedAuthBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  static const _glows = [
    _Glow(x: 0.15, y: 0.18, radius: 170, color: AppColors.primary, alpha: 0.20, speed: 1),
    _Glow(x: 0.85, y: 0.35, radius: 140, color: AppColors.streakFlame, alpha: 0.12, speed: 0.7),
    _Glow(x: 0.4, y: 0.9, radius: 190, color: AppColors.secondary, alpha: 0.10, speed: 0.5),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.dark,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF17181B), Color(0xFF111214)],
              ),
            ),
          ),
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => CustomPaint(
                painter: _GlowPainter(glows: _glows, progress: _controller.value),
              ),
            ),
          ),
          const MusicMotifLayer(variant: MusicBackdrop.auth),
          widget.child,
        ],
      ),
    );
  }
}

class _Glow {
  const _Glow({
    required this.x,
    required this.y,
    required this.radius,
    required this.color,
    required this.alpha,
    required this.speed,
  });

  final double x;
  final double y;
  final double radius;
  final Color color;
  final double alpha;
  final double speed;
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.glows, required this.progress});

  final List<_Glow> glows;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final g in glows) {
      final t = progress * pi * 2 * g.speed;
      final center = Offset(g.x * size.width + sin(t) * 24, g.y * size.height + cos(t) * 18);
      final paint = Paint()
        ..color = g.color.withValues(alpha: g.alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 80);
      canvas.drawCircle(center, g.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.progress != progress;
}
