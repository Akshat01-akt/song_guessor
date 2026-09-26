import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Which music motifs a screen gets — same family as the website's
/// MusicBackdrop (website/src/components/music-backdrop.tsx).
enum MusicBackdrop { home, play, ranks, profile, quiz, auth }

/// Wraps [child] with a slow, low-contrast music backdrop: rising notes, a
/// sliding sound wave, a spinning record or equalizer bars. Purely
/// decorative; it stands still when the system asks to reduce motion.
class MusicBackground extends StatelessWidget {
  const MusicBackground({super.key, required this.variant, required this.child});

  final MusicBackdrop variant;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: MusicMotifLayer(key: ValueKey(variant), variant: variant),
          ),
        ),
        child,
      ],
    );
  }
}

/// The animated painting on its own, for screens that stack their own
/// backdrop (the auth screens' glows).
class MusicMotifLayer extends StatefulWidget {
  const MusicMotifLayer({super.key, required this.variant});

  final MusicBackdrop variant;

  @override
  State<MusicMotifLayer> createState() => _MusicMotifLayerState();
}

class _MusicMotifLayerState extends State<MusicMotifLayer> with SingleTickerProviderStateMixin {
  // Every motion below completes a whole number of cycles per loop, so the
  // 30-second repeat is seamless.
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _MusicPainter(
                variant: widget.variant,
                progress: _controller.value,
                // Motifs sit a touch stronger on dark backgrounds to read equally.
                strength: brightness == Brightness.dark ? 1.0 : 0.8,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Layers {
  const _Layers({this.notes = 0, this.wave = false, this.disc = false, this.bars = false, this.headphones = false});

  final int notes;
  final bool wave;
  final bool disc;
  final bool bars;
  final bool headphones;
}

class _Note {
  const _Note(this.icon, this.x, this.size, this.speed, this.offset, this.drift);

  final IconData icon;
  final double x; // 0..1 of width
  final double size;
  final int speed; // rises per 30s loop
  final double offset; // 0..1 phase
  final double drift; // px of sideways sway
}

class _MusicPainter extends CustomPainter {
  _MusicPainter({required this.variant, required this.progress, required this.strength});

  final MusicBackdrop variant;
  final double progress;
  final double strength;

  static const _layers = {
    MusicBackdrop.home: _Layers(notes: 8, wave: true),
    MusicBackdrop.play: _Layers(notes: 5, disc: true),
    MusicBackdrop.ranks: _Layers(notes: 4, bars: true),
    MusicBackdrop.profile: _Layers(notes: 4, wave: true, headphones: true),
    MusicBackdrop.quiz: _Layers(wave: true, disc: true),
    MusicBackdrop.auth: _Layers(notes: 8, wave: true),
  };

  static const _notes = [
    _Note(Icons.music_note_rounded, 0.06, 26, 1, 0.10, 20),
    _Note(Icons.audiotrack_rounded, 0.20, 18, 2, 0.55, -16),
    _Note(Icons.queue_music_rounded, 0.33, 28, 1, 0.35, 24),
    _Note(Icons.music_note_rounded, 0.48, 20, 2, 0.80, -20),
    _Note(Icons.library_music_outlined, 0.62, 22, 1, 0.02, 16),
    _Note(Icons.audiotrack_rounded, 0.75, 30, 1, 0.70, -24),
    _Note(Icons.music_note_rounded, 0.87, 18, 2, 0.30, 18),
    _Note(Icons.graphic_eq_rounded, 0.94, 24, 1, 0.60, -12),
  ];

  // Aurora colours per screen: top-left, right, bottom — same as the website.
  static const _aurora = {
    MusicBackdrop.home: [AppColors.primary, AppColors.streakFlame, AppColors.secondary],
    MusicBackdrop.play: [AppColors.primary, AppColors.info, AppColors.streakFlame],
    MusicBackdrop.ranks: [AppColors.scoreGold, AppColors.primary, Color(0xFFB08868)],
    MusicBackdrop.profile: [AppColors.secondary, AppColors.streakFlame, AppColors.primary],
    MusicBackdrop.quiz: [AppColors.primary, AppColors.info, AppColors.secondary],
    MusicBackdrop.auth: [AppColors.primary, AppColors.streakFlame, AppColors.secondary],
  };

  // Twinkling specks: x, y (fractions of the screen), phase.
  static const _specks = [
    (0.08, 0.14, 0.0), (0.22, 0.38, 0.35), (0.36, 0.09, 0.65), (0.51, 0.27, 0.18),
    (0.64, 0.12, 0.78), (0.79, 0.33, 0.48), (0.91, 0.18, 0.08), (0.14, 0.62, 0.55),
    (0.43, 0.71, 0.28), (0.70, 0.58, 0.72), (0.86, 0.76, 0.22), (0.30, 0.86, 0.85),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final layers = _layers[variant]!;
    _paintAurora(canvas, size);
    _paintSpecks(canvas, size);
    if (layers.disc) _paintDisc(canvas, size);
    if (layers.headphones) _paintHeadphones(canvas, size);
    if (layers.bars) _paintBars(canvas, size);
    if (layers.wave) _paintWave(canvas, size);
    for (final note in _notes.take(layers.notes)) {
      _paintNote(canvas, size, note);
    }
  }

  /// Three big soft glows drifting on slow loops (radial gradients rather
  /// than blur filters — much cheaper to paint every frame).
  void _paintAurora(Canvas canvas, Size size) {
    final colors = _aurora[variant]!;
    final t = progress * pi * 2;
    final longest = size.longestSide;
    final blobs = [
      (Offset(size.width * 0.1 + sin(t) * 30, size.height * 0.05 + cos(t) * 24), longest * 0.55, colors[0]),
      (Offset(size.width * 0.95 - sin(t) * 26, size.height * 0.4 + sin(t * 2) * 30), longest * 0.45, colors[1]),
      (Offset(size.width * 0.4 + cos(t) * 34, size.height * 1.02 - sin(t) * 20), longest * 0.5, colors[2]),
    ];
    for (final (center, radius, color) in blobs) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color.withValues(alpha: 0.16 * strength), color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  void _paintSpecks(Canvas canvas, Size size) {
    for (final (i, (x, y, phase)) in _specks.indexed) {
      // Each speck twinkles four times per 30s loop, at its own phase.
      final p = (progress * 4 + phase) % 1.0;
      final glow = sin(p * pi);
      final color = i % 3 == 0 ? AppColors.streakFlame : AppColors.primary;
      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        1 + glow * 1.4,
        Paint()..color = color.withValues(alpha: 0.6 * glow * strength),
      );
    }
  }

  void _paintNote(Canvas canvas, Size size, _Note note) {
    final t = (progress * note.speed + note.offset) % 1.0;
    // Fade in at the bottom, out near the top.
    final fade = t < 0.12 ? t / 0.12 : (t > 0.85 ? (1 - t) / 0.15 : 1.0);
    final color = (note.x * 10).round().isOdd ? AppColors.streakFlame : AppColors.primary;
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(note.icon.codePoint),
        style: TextStyle(
          fontFamily: note.icon.fontFamily,
          package: note.icon.fontPackage,
          fontSize: note.size,
          color: color.withValues(alpha: 0.16 * fade * strength),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = note.x * size.width + sin(t * pi * 2) * note.drift;
    final dy = size.height + note.size - t * (size.height + note.size * 2);
    canvas.save();
    canvas.translate(dx, dy);
    canvas.rotate((t - 0.5) * 0.4);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  void _paintWave(Canvas canvas, Size size) {
    void wave(Color color, double amplitude, double baseline, int cycles, double width, int direction) {
      final path = Path();
      final phase = progress * pi * 2 * cycles * direction;
      for (var x = 0.0; x <= size.width; x += 4) {
        final y = baseline + sin(x / size.width * pi * 3 + phase) * amplitude;
        x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color.withValues(alpha: 0.18 * strength),
      );
    }

    wave(AppColors.primary, 22, size.height - 70, 2, 2, 1);
    wave(AppColors.streakFlame, 14, size.height - 50, 1, 1.5, -1);
  }

  void _paintDisc(Canvas canvas, Size size) {
    final center = Offset(size.width + 20, -20);
    final radius = min(size.width, 420.0) * 0.55;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppColors.primary.withValues(alpha: 0.08 * strength);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * pi * 2);
    for (var r = radius * 0.3; r <= radius; r += 9) {
      canvas.drawCircle(Offset.zero, r, paint..strokeWidth = 1);
    }
    // The label's highlight makes the turning visible.
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.75),
      0,
      pi / 3,
      false,
      paint..strokeWidth = 6,
    );
    canvas.restore();
  }

  void _paintHeadphones(Canvas canvas, Size size) {
    final icon = Icons.headphones_rounded;
    final bob = sin(progress * pi * 2 * 2) * 10;
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: min(size.width * 0.6, 280),
          color: AppColors.secondary.withValues(alpha: 0.06 * strength),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(size.width - painter.width * 0.7, 90 + bob));
  }

  void _paintBars(Canvas canvas, Size size) {
    const count = 24;
    final gap = size.width / count;
    final maxHeight = min(size.height * 0.22, 180.0);
    for (var i = 0; i < count; i++) {
      final beat = (sin(progress * pi * 2 * (6 + i % 4) + i * 1.3) + 1) / 2;
      final h = maxHeight * (0.3 + 0.7 * beat);
      final color = i % 4 == 0 ? AppColors.streakFlame : AppColors.primary;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * gap + gap * 0.3, size.height - h, gap * 0.4, h),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = color.withValues(alpha: 0.08 * strength),
      );
    }
  }

  @override
  bool shouldRepaint(_MusicPainter old) =>
      old.progress != progress || old.variant != variant || old.strength != strength;
}
