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
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedAuthBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Pulsing logo with glow + outward sonar ripples ──
              Stack(
                alignment: Alignment.center,
                children: [
                  const _RippleRing(delay: Duration.zero),
                  const _RippleRing(delay: Duration(milliseconds: 1200)),
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final scale = 1.0 + _pulseController.value * 0.08;
                      final glowOpacity = 0.25 + _pulseController.value * 0.25;
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: glowOpacity),
                                blurRadius: 50,
                                spreadRadius: 15,
                              ),
                              BoxShadow(
                                color: AppColors.secondary.withValues(alpha: glowOpacity * 0.4),
                                blurRadius: 80,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primary.withValues(alpha: 0.2),
                                  AppColors.secondary.withValues(alpha: 0.15),
                                ],
                              ),
                              border: Border.all(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.music_note_rounded,
                              size: 56,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      );
                    },
                  ).animate().scaleXY(
                    begin: 0.0,
                    end: 1.0,
                    duration: 600.ms,
                    curve: Curves.easeOutBack,
                  ).fadeIn(duration: 400.ms),
                ],
              ),

              const SizedBox(height: AppSpacing.xxl),

              // ── App name with shimmer glow ──
              ShaderMask(
                shaderCallback: (bounds) {
                  return LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.secondary,
                      AppColors.primary,
                    ],
                  ).createShader(bounds);
                },
                child: Text(
                  AppConstants.appName,
                  style: AppTypography.displayLarge.copyWith(
                    color: Colors.white,
                    letterSpacing: 1.5,
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: 300.ms, duration: 500.ms)
                  .slideY(begin: 0.3, end: 0, duration: 500.ms, curve: Curves.easeOut),

              const SizedBox(height: AppSpacing.md),

              // ── Tagline ──
              Text(
                'Guess the beat. Own the streak.',
                style: AppTypography.bodyLarge.copyWith(
                  color: Colors.white.withValues(alpha: 0.6),
                  letterSpacing: 0.5,
                ),
              )
                  .animate()
                  .fadeIn(delay: 600.ms, duration: 500.ms)
                  .slideY(begin: 0.3, end: 0),

              const SizedBox(height: AppSpacing.xxxl),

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
                child: const EqualizerBars(barCount: 5, height: 28),
              )
                  .animate()
                  .fadeIn(delay: 900.ms, duration: 400.ms)
                  .scaleXY(begin: 0.8, end: 1.0, delay: 900.ms, duration: 400.ms),
            ],
          ),
        ),
      ),
    );
  }
}

/// An outward-expanding, fading ring behind the logo — a "sonar ping" that
/// reinforces the listening/music motif alongside the equalizer.
class _RippleRing extends StatelessWidget {
  const _RippleRing({required this.delay});

  final Duration delay;

  @override
  Widget build(BuildContext context) {
    return Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.5), width: 1.5),
          ),
        )
        .animate(onPlay: (c) => c.repeat())
        .scaleXY(begin: 1.0, end: 2.4, delay: delay, duration: 2400.ms, curve: Curves.easeOut)
        .fadeOut(delay: delay, duration: 2400.ms, curve: Curves.easeOut);
  }
}
