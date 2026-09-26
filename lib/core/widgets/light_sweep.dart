import 'package:flutter/material.dart';

/// A soft band of light that crosses [child] every few seconds — the
/// website's `.sweep`. Sits on top of the child; purely decorative.
class LightSweep extends StatefulWidget {
  const LightSweep({super.key, required this.child, this.color = Colors.white, this.strength = 0.14});

  final Widget child;
  final Color color;
  final double strength;

  @override
  State<LightSweep> createState() => _LightSweepState();
}

class _LightSweepState extends State<LightSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6));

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
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _loop,
                builder: (context, _) => CustomPaint(
                  painter: _SweepPainter(t: _loop.value, color: widget.color, strength: widget.strength),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SweepPainter extends CustomPainter {
  _SweepPainter({required this.t, required this.color, required this.strength});

  final double t;
  final Color color;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    // Crosses during the first 45% of the loop, then rests.
    if (t > 0.45) return;
    final p = Curves.easeInOut.transform(t / 0.45);
    final x = -size.width * 0.5 + p * size.width * 2;
    final band = Rect.fromLTWH(x - size.width * 0.3, 0, size.width * 0.6, size.height);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0), color.withValues(alpha: strength), color.withValues(alpha: 0)],
          transform: const GradientRotation(0.3),
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.t != t;
}
