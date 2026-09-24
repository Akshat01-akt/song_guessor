import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../quiz/domain/models/quiz_models.dart';
import '../../quiz/presentation/game_mode_style.dart';
import '../data/quiz_pack_api.dart';
import '../domain/models/quiz_pack.dart';

/// Play tab: every game mode, the ones still in development (marked
/// "Soon"), then the curated quiz packs from the backend.
class PlayTab extends ConsumerWidget {
  const PlayTab({super.key});

  /// Planned modes that need new data sources or real-time infrastructure
  /// (lyrics licensing, stem separation, WebSocket rooms) — shown so players
  /// know what's coming, but not playable yet.
  static const _comingSoon = [
    (icon: Icons.lyrics_rounded, title: 'Complete the Lyrics', subtitle: 'Fill in the missing words'),
    (icon: Icons.emoji_emotions_rounded, title: 'Emoji Song', subtitle: 'Decode the emoji clues'),
    (icon: Icons.piano_rounded, title: 'Instrumental', subtitle: 'No vocals — just the music'),
    (icon: Icons.fast_rewind_rounded, title: 'Reverse Song', subtitle: 'Can you guess it backwards?'),
    (icon: Icons.graphic_eq_rounded, title: 'Audio Round', subtitle: 'Only the drums, bass or vocals'),
    (icon: Icons.sports_mma_rounded, title: '1v1 Battle', subtitle: 'Same songs, head to head'),
    (icon: Icons.groups_rounded, title: 'Multiplayer Room', subtitle: 'Play live with friends'),
    (icon: Icons.emoji_events_rounded, title: 'Tournament', subtitle: 'Qualify, advance, win'),
  ];

  static const _packIcons = {
    'retro': Icons.radio_rounded,
    'star': Icons.star_rounded,
    'movie': Icons.movie_rounded,
    'guitar': Icons.music_note_rounded,
    'mic': Icons.mic_external_on_rounded,
    'heart': Icons.favorite_rounded,
    'dance': Icons.nightlife_rounded,
    'country': Icons.landscape_rounded,
  };

  static Color _parseHex(String hex) =>
      Color(int.tryParse('FF${hex.replaceFirst('#', '')}', radix: 16) ?? AppColors.primary.toARGB32());

  Future<void> _startPack(BuildContext context, WidgetRef ref, QuizPack pack) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: AppLoader(size: 32)),
    );
    try {
      final quiz = await ref.read(quizPackApiProvider).createPackQuiz(pack.id);
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) context.push('/quiz/play', extra: quiz);
    } catch (e) {
      if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
      if (context.mounted) context.showSnackBar(mapErrorToMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packs = ref.watch(quizPacksProvider);

    return SafeArea(
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => ref.refresh(quizPacksProvider.future).catchError((_) => <QuizPack>[]),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            AppSpacing.lg,
            AppSpacing.pageHorizontal,
            AppSpacing.xxl,
          ),
          children: [
            const _SectionLabel('Game modes'),
            const SizedBox(height: AppSpacing.sm),
            _TwoColumnGrid(
              children: [
                for (final (i, mode) in GameMode.values.indexed)
                  QuizTypeCard(
                    icon: mode.icon,
                    title: mode.displayName,
                    subtitle: mode.tagline,
                    accentColor: mode.color,
                    onTap: () => context.push('/quiz/config', extra: mode),
                  ).animate().fadeIn(delay: (i * 50).ms, duration: 300.ms).slideY(begin: 0.12, end: 0),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),

            const _SectionLabel('Quiz packs'),
            const SizedBox(height: AppSpacing.sm),
            packs.when(
              data: (items) => items.isEmpty
                  ? const AppCard(child: Text('No quiz packs available right now.'))
                  : _TwoColumnGrid(
                      children: [
                        for (final (i, pack) in items.indexed)
                          QuizTypeCard(
                                icon: _packIcons[pack.icon] ?? Icons.library_music_rounded,
                                title: pack.title,
                                subtitle:
                                    '${pack.questionCount} songs · '
                                    '${pack.difficulty.name[0].toUpperCase()}${pack.difficulty.name.substring(1)}',
                                accentColor: _parseHex(pack.accentColor),
                                badge: pack.bestScore == null ? null : 'Best ${Formatters.score(pack.bestScore!)}',
                                onTap: () => _startPack(context, ref, pack),
                              )
                              .animate()
                              .fadeIn(delay: (240 + i * 50).ms, duration: 300.ms)
                              .slideY(begin: 0.12, end: 0),
                      ],
                    ),
              loading: () => _TwoColumnGrid(
                children: [for (var i = 0; i < 4; i++) const ShimmerPlaceholder(height: QuizTypeCard.height)],
              ),
              error: (e, _) => AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: Text(mapErrorToMessage(e), style: AppTypography.bodyMedium)),
                    TextButton(onPressed: () => ref.invalidate(quizPacksProvider), child: const Text('Retry')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            const _SectionLabel('Coming soon'),
            const SizedBox(height: AppSpacing.sm),
            _TwoColumnGrid(
              children: [
                for (final mode in _comingSoon)
                  QuizTypeCard(
                    icon: mode.icon,
                    title: mode.title,
                    subtitle: mode.subtitle,
                    accentColor: context.colors.textSecondary,
                    badge: 'Soon',
                    onTap: () => context.showSnackBar('${mode.title} is coming soon'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TwoColumnGrid extends StatelessWidget {
  const _TwoColumnGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var row = 0; row < children.length; row += 2) ...[
          if (row > 0) const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: children[row]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: row + 1 < children.length ? children[row + 1] : const SizedBox.shrink()),
            ],
          ),
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppTypography.label.copyWith(color: context.colors.textSecondary, letterSpacing: 1.1),
    );
  }
}
