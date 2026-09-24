import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/widgets.dart';
import '../../features/auth/presentation/auth_notifier.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/daily/presentation/daily_challenge_screen.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/quiz/domain/models/quiz_models.dart';
import '../../features/quiz/presentation/quiz_config_screen.dart';
import '../../features/quiz/presentation/quiz_play_screen.dart';

/// Bridges Riverpod's [authNotifierProvider] to go_router's
/// [GoRouter.refreshListenable], so a login/logout/session-restore change
/// re-runs [redirect] without any screen having to call `context.go`
/// itself.
class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(Ref ref) {
    ref.listen(authNotifierProvider, (previous, next) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _AuthRefreshListenable(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final location = state.matchedLocation;
      final onSplash = location == '/splash';
      final onAuthScreen =
          location == '/login' || location == '/register' || location == '/forgot-password';

      if (authState.isLoading) return onSplash ? null : '/splash';

      final isAuthenticated = authState.value != null;
      if (!isAuthenticated) return onAuthScreen ? null : '/login';
      if (onAuthScreen || onSplash) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeShell()),
      GoRoute(path: '/daily', builder: (context, state) => const DailyChallengeScreen()),
      GoRoute(
        path: '/quiz/config',
        // extra: a QuizSourceType (Classic from that source) or a GameMode
        // (that mode, with Artist preselected for album guessing — its
        // albums are far more guessable than a random pool's compilations).
        builder: (context, state) => switch (state.extra) {
          final QuizSourceType sourceType => QuizConfigScreen(sourceType: sourceType),
          final GameMode gameMode => QuizConfigScreen(
            gameMode: gameMode,
            sourceType: gameMode == GameMode.albumGuess ? QuizSourceType.artist : QuizSourceType.random,
          ),
          _ => const QuizConfigScreen(sourceType: QuizSourceType.random),
        },
      ),
      GoRoute(
        path: '/quiz/play',
        builder: (context, state) {
          final quiz = state.extra;
          if (quiz is! Quiz) {
            return Scaffold(
              body: SafeArea(
                child: AppErrorState(
                  message: 'This quiz could not be loaded.',
                  retryLabel: 'Back to home',
                  onRetry: () => context.go('/home'),
                ),
              ),
            );
          }
          return QuizPlayScreen(quiz: quiz);
        },
      ),
    ],
  );
});
