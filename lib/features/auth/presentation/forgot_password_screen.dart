import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_repository.dart';

/// Two-step password reset: enter email → backend emails a 6-digit code →
/// enter the code and a new password. On success the user goes back to
/// login to sign in with the new password.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailFormKey = GlobalKey<FormState>();
  final _resetFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _codeSent = false;
  bool _isSubmitting = false;
  bool _isResending = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String get _email => _emailController.text.trim();

  Future<void> _sendCode() async {
    if (!(_emailFormKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email: _email);
      if (mounted) setState(() => _codeSent = true);
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _resendCode() async {
    setState(() => _isResending = true);
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email: _email);
      if (mounted) context.showSnackBar('A new code is on its way to $_email');
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!(_resetFormKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .resetPassword(
            email: _email,
            otp: _otpController.text.trim(),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      context.showSnackBar('Password updated — log in with your new password');
      context.go('/login');
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedAuthBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal + 4,
                    vertical: AppSpacing.xl,
                  ),
                  child: Column(
                    children: [
                      _buildHeader(),
                      const SizedBox(height: AppSpacing.xxl),
                      GlassContainer(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: _codeSent ? _buildResetForm() : _buildEmailForm(),
                            ),
                          )
                          .animate()
                          .fadeIn(delay: 150.ms, duration: 450.ms)
                          .slideY(begin: 0.08, end: 0, delay: 150.ms, duration: 450.ms),
                      const SizedBox(height: AppSpacing.xl),
                      TextButton(
                        onPressed: () => context.go('/login'),
                        child: Text(
                          'Back to log in',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: AppSpacing.xs,
                left: AppSpacing.xs,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => context.canPop() ? context.pop() : context.go('/login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: 72,
      height: 72,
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
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Icon(
        _codeSent ? Icons.mark_email_read_outlined : Icons.lock_reset_rounded,
        size: 34,
        color: AppColors.primary,
      ),
    ).animate().scaleXY(begin: 0.5, end: 1, duration: 500.ms, curve: Curves.easeOutBack);
  }

  Widget _buildTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.headline.copyWith(color: Colors.white)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: AppTypography.bodyMedium.copyWith(color: Colors.white.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildEmailForm() {
    return Form(
      key: _emailFormKey,
      child: Column(
        key: const ValueKey('email-step'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(
            'Forgot password?',
            "Enter your account's email and we'll send you a 6-digit code to reset it.",
          ),
          AppTextField(
            controller: _emailController,
            label: 'Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(label: 'Send code', isLoading: _isSubmitting, onPressed: _sendCode),
        ],
      ),
    );
  }

  Widget _buildResetForm() {
    return Form(
      key: _resetFormKey,
      child: Column(
        key: const ValueKey('reset-step'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitle(
            'Check your email',
            'If $_email has an account, we sent a 6-digit code to it. '
                'It expires in 10 minutes.',
          ),
          AppTextField(
            controller: _otpController,
            label: '6-digit code',
            prefixIcon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            validator: Validators.otp,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _passwordController,
            label: 'New password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            validator: Validators.password,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _confirmController,
            label: 'Confirm new password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            validator: (value) =>
                value != _passwordController.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: 'Reset password',
            isLoading: _isSubmitting,
            onPressed: _resetPassword,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: _isSubmitting ? null : () => setState(() => _codeSent = false),
                child: Text(
                  'Change email',
                  style: AppTypography.caption.copyWith(color: AppColors.secondary),
                ),
              ),
              TextButton(
                onPressed: _isResending || _isSubmitting ? null : _resendCode,
                child: Text(
                  _isResending ? 'Sending...' : 'Resend code',
                  style: AppTypography.caption.copyWith(color: AppColors.secondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
