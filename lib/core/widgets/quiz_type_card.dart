import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radius.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../utils/context_extensions.dart';
import 'animated_watermark.dart';
import 'equalizer_bars.dart';
import 'pressable_scale.dart';

/// Home-screen tile for a quiz mode (Artist / Genre / Playlist / Daily
/// Challenge), sized for a two-column grid. The accent color tints a faint
/// wash, the icon tile and a watermark icon, so each mode keeps its own
/// identity without the card getting loud.
///
/// Touch feedback (same idea as the website's HoverCard): a tap sends a
/// ripple out from the finger, equalizer bars rise along the bottom while
/// pressed and the icon bounces. With a mouse, a glow follows the pointer.
class QuizTypeCard extends StatefulWidget {
  const QuizTypeCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.accentColor = AppColors.primary,
    this.badge,
  });

  static const double height = 176;

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color accentColor;

  /// Optional small pill in the top-right corner (e.g. "Soon"); replaces
  /// the arrow button when set.
  final String? badge;

  @override
  State<QuizTypeCard> createState() => _QuizTypeCardState();
}

class _QuizTypeCardState extends State<QuizTypeCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  Offset? _rippleOrigin;
  Offset? _hover;
  bool _pressed = false;

  bool get _enabled => widget.onTap != null;

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    if (!_enabled || MediaQuery.disableAnimationsOf(context)) return;
    setState(() {
      _pressed = true;
      _rippleOrigin = e.localPosition;
    });
    _ripple.forward(from: 0);
  }

  void _up() {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final icon = widget.icon;
    final accentColor = widget.accentColor;
    final badge = widget.badge;
    final subtitle = widget.subtitle;
    return PressableScale(
      onTap: widget.onTap,
      child: Container(
        height: QuizTypeCard.height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: AppRadius.xlRadius,
          color: colors.surface,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.alphaBlend(accentColor.withValues(alpha: 0.10), colors.surface),
              colors.surface,
            ],
          ),
          border: Border.all(color: colors.divider),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.18 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Listener(
          onPointerDown: _down,
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: MouseRegion(
            onHover: _enabled ? (e) => setState(() => _hover = e.localPosition) : null,
            onExit: (_) => setState(() => _hover = null),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _ripple,
                      builder: (context, _) => CustomPaint(
                        painter: _CardFxPainter(
                          accent: accentColor,
                          rippleOrigin: _rippleOrigin,
                          rippleT: _ripple.isAnimating ? _ripple.value : null,
                          hover: _hover,
                        ),
                      ),
                    ),
                  ),
                ),
                // Equalizer that rises along the bottom edge while pressed.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: AnimatedSlide(
                      offset: _pressed ? Offset.zero : const Offset(0, 1),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                      child: AnimatedOpacity(
                        opacity: _pressed ? 1 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Center(
                          child: _pressed
                              ? EqualizerBars(color: accentColor.withValues(alpha: 0.4), barCount: 12, height: 26)
                              : const SizedBox(height: 26),
                        ),
                      ),
                    ),
                  ),
                ),
                // Corner icon animated to match its meaning (rings for a mic, a
                // spinning record, a flickering flame...).
                Positioned(
                  right: -22,
                  bottom: -22,
                  child: AnimatedWatermark(icon: icon, color: accentColor, opacity: 0.09),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Icon tile gives a springy bop on each tap.
                          AnimatedBuilder(
                            animation: _ripple,
                            builder: (context, child) {
                              final t = _ripple.isAnimating ? _ripple.value : 0.0;
                              final wave = sin(t * pi * 2) * (1 - t);
                              return Transform.rotate(
                                angle: -0.14 * wave,
                                child: Transform.scale(scale: 1 + 0.14 * sin(t * pi) * (1 - t * 0.5), child: child),
                              );
                            },
                            child: Container(
                              height: 46,
                              width: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: AppRadius.mdRadius,
                                color: accentColor.withValues(alpha: 0.16),
                              ),
                              child: Icon(icon, color: accentColor, size: 24),
                            ),
                          ),
                          const Spacer(),
                          if (badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.14),
                                borderRadius: AppRadius.fullRadius,
                              ),
                              child: Text(
                                badge,
                                style: AppTypography.caption.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            Container(
                              height: 28,
                              width: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colors.surfaceElevated,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: accentColor,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        widget.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tap ripple (a filled wash plus a sonar ring) and the hover glow.
class _CardFxPainter extends CustomPainter {
  _CardFxPainter({required this.accent, this.rippleOrigin, this.rippleT, this.hover});

  final Color accent;
  final Offset? rippleOrigin;
  final double? rippleT;
  final Offset? hover;

  @override
  void paint(Canvas canvas, Size size) {
    final hover = this.hover;
    if (hover != null) {
      canvas.drawCircle(
        hover,
        140,
        Paint()
          ..shader = RadialGradient(
            colors: [accent.withValues(alpha: 0.20), accent.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: hover, radius: 140)),
      );
    }

    final origin = rippleOrigin;
    final t = rippleT;
    if (origin == null || t == null) return;
    final eased = Curves.easeOutCubic.transform(t);
    final maxRadius = size.longestSide * 1.1;
    canvas.drawCircle(origin, maxRadius * eased, Paint()..color = accent.withValues(alpha: 0.16 * (1 - t)));
    canvas.drawCircle(
      origin,
      maxRadius * 0.6 * eased,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = accent.withValues(alpha: 0.45 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_CardFxPainter old) =>
      old.rippleT != rippleT || old.hover != hover || old.rippleOrigin != rippleOrigin || old.accent != accent;
}
