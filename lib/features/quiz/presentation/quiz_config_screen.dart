import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/dio_error_mapper.dart';
import '../../../core/utils/context_extensions.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../data/quiz_repository.dart';
import '../domain/models/music_catalog_models.dart';
import '../domain/models/quiz_models.dart';
import 'game_mode_style.dart';
import 'quiz_source_style.dart';

/// Configures and starts a quiz in [gameMode]. The player can switch the
/// song source (starting from [sourceType]); the body adapts to it: random
/// needs no extra input, artist/genre/playlist each need a selection before
/// "Start quiz" is enabled.
class QuizConfigScreen extends ConsumerStatefulWidget {
  const QuizConfigScreen({super.key, this.gameMode = GameMode.classic, required this.sourceType});

  final GameMode gameMode;
  final QuizSourceType sourceType;

  @override
  ConsumerState<QuizConfigScreen> createState() => _QuizConfigScreenState();
}

class _QuizConfigScreenState extends ConsumerState<QuizConfigScreen> {
  late QuizSourceType _source = widget.sourceType;
  QuizDifficulty _difficulty = QuizDifficulty.medium;
  int _questionCount = AppConstants.defaultQuestionCount;

  final _artistSearchController = TextEditingController();
  final _artistDebouncer = Debouncer();
  List<ArtistSearchResult> _artistResults = [];
  ArtistSearchResult? _selectedArtist;
  bool _isSearchingArtists = false;

  bool _isLoadingGenres = false;
  List<Genre> _genres = [];
  Genre? _selectedGenre;

  final _playlistFormKey = GlobalKey<FormState>();
  final _playlistUrlController = TextEditingController();
  bool _isImportingPlaylist = false;
  ImportedPlaylist? _importedPlaylist;

  bool _isStarting = false;

  @override
  void initState() {
    super.initState();
    if (_source == QuizSourceType.genre) _loadGenres();
  }

  @override
  void dispose() {
    _artistSearchController.dispose();
    _artistDebouncer.dispose();
    _playlistUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadGenres() async {
    setState(() => _isLoadingGenres = true);
    try {
      final genres = await ref.read(quizRepositoryProvider).listGenres();
      if (mounted) setState(() => _genres = genres);
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isLoadingGenres = false);
    }
  }

  void _onArtistQueryChanged(String query) {
    _artistDebouncer.run(() async {
      final trimmed = query.trim();
      if (trimmed.length < 2) {
        if (mounted) setState(() => _artistResults = []);
        return;
      }
      setState(() => _isSearchingArtists = true);
      try {
        final results = await ref.read(quizRepositoryProvider).searchArtists(trimmed);
        if (mounted) setState(() => _artistResults = results);
      } catch (e) {
        if (mounted) context.showSnackBar(mapErrorToMessage(e));
      } finally {
        if (mounted) setState(() => _isSearchingArtists = false);
      }
    });
  }

  Future<void> _importPlaylist() async {
    if (!(_playlistFormKey.currentState?.validate() ?? false)) return;
    setState(() => _isImportingPlaylist = true);
    try {
      final playlist = await ref
          .read(quizRepositoryProvider)
          .importPlaylist(_playlistUrlController.text.trim());
      if (mounted) setState(() => _importedPlaylist = playlist);
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isImportingPlaylist = false);
    }
  }

  /// Song sources offered for this game mode — a single artist can't make
  /// a Guess the Artist quiz.
  List<QuizSourceType> get _sources => [
    QuizSourceType.random,
    if (widget.gameMode != GameMode.artistGuess) QuizSourceType.artist,
    QuizSourceType.genre,
    QuizSourceType.playlist,
  ];

  void _selectSource(QuizSourceType source) {
    setState(() => _source = source);
    if (source == QuizSourceType.genre && _genres.isEmpty && !_isLoadingGenres) _loadGenres();
  }

  bool get _canStart => switch (_source) {
    QuizSourceType.random || QuizSourceType.custom || QuizSourceType.pack || QuizSourceType.daily => true,
    QuizSourceType.artist => _selectedArtist != null,
    QuizSourceType.genre => _selectedGenre != null,
    QuizSourceType.playlist => _importedPlaylist != null,
  };

  Future<void> _start() async {
    setState(() => _isStarting = true);
    try {
      final quiz = await ref
          .read(quizRepositoryProvider)
          .createQuiz(
            sourceType: _source,
            difficulty: _difficulty,
            gameMode: widget.gameMode,
            questionCount: _questionCount,
            providerArtistIds: _selectedArtist == null
                ? const []
                : [_selectedArtist!.providerArtistId],
            genreNames: _selectedGenre == null ? const [] : [_selectedGenre!.name],
            playlistIds: _importedPlaylist == null ? const [] : [_importedPlaylist!.id],
          );
      if (mounted) context.push('/quiz/play', extra: quiz);
    } catch (e) {
      if (mounted) context.showSnackBar(mapErrorToMessage(e));
    } finally {
      if (mounted) setState(() => _isStarting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.gameMode == GameMode.classic
        ? _modeMeta(_source)
        : (title: widget.gameMode.displayName, subtitle: widget.gameMode.tagline);
    return Scaffold(
      appBar: AppBar(title: Text(meta.title)),
      body: MusicBackground(
        variant: MusicBackdrop.play,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              AppSpacing.md,
              AppSpacing.pageHorizontal,
              AppSpacing.xxl,
            ),
            children: [
              Text(
                meta.subtitle,
                style: AppTypography.bodyMedium,
              ).animate().fadeIn(duration: 250.ms),
              const SizedBox(height: AppSpacing.xl),
              Text('Song source', style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final source in _sources)
                    ChoiceChip(
                      avatar: Icon(source.icon, size: 16, color: source == _source ? Colors.black : source.color),
                      label: Text(source == QuizSourceType.random ? 'Random' : source.displayName.split(' ').first),
                      selected: source == _source,
                      showCheckmark: false,
                      selectedColor: source.color,
                      labelStyle: AppTypography.label.copyWith(color: source == _source ? Colors.black : null),
                      onSelected: (_) => _selectSource(source),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildModeSection().animate().fadeIn(delay: 60.ms, duration: 250.ms),
              const SizedBox(height: AppSpacing.xl),
              Text('Difficulty', style: AppTypography.title),
              const SizedBox(height: AppSpacing.sm),
              _DifficultySelector(
                value: _difficulty,
                onChanged: (d) => setState(() => _difficulty = d),
              ),
              // Streak/lives run until the player is out — no count to pick.
              if (!widget.gameMode.isEndless) ...[
                const SizedBox(height: AppSpacing.xl),
                Text('Questions', style: AppTypography.title),
                const SizedBox(height: AppSpacing.sm),
                _QuestionCountStepper(
                  value: _questionCount,
                  onChanged: (v) => setState(() => _questionCount = v),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              AppButton(label: 'Start quiz', isLoading: _isStarting, onPressed: _canStart ? _start : null),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeSection() {
    return switch (_source) {
      QuizSourceType.random => const _RandomModeCard(),
      QuizSourceType.artist => _ArtistModeSection(
        controller: _artistSearchController,
        onQueryChanged: _onArtistQueryChanged,
        isSearching: _isSearchingArtists,
        results: _artistResults,
        selected: _selectedArtist,
        onSelect: (a) => setState(() {
          _selectedArtist = a;
          if (a != null) _artistResults = [];
        }),
      ),
      QuizSourceType.genre => _GenreModeSection(
        isLoading: _isLoadingGenres,
        genres: _genres,
        selected: _selectedGenre,
        onSelect: (g) => setState(() => _selectedGenre = g),
      ),
      QuizSourceType.playlist => _PlaylistModeSection(
        formKey: _playlistFormKey,
        controller: _playlistUrlController,
        isImporting: _isImportingPlaylist,
        imported: _importedPlaylist,
        onImport: _importPlaylist,
        onClear: () => setState(() {
          _importedPlaylist = null;
          _playlistUrlController.clear();
        }),
      ),
      QuizSourceType.custom || QuizSourceType.pack || QuizSourceType.daily => const SizedBox.shrink(),
    };
  }

  ({String title, String subtitle}) _modeMeta(QuizSourceType type) => switch (type) {
    QuizSourceType.random => (
      title: 'Random Quiz',
      subtitle: "We'll pull a random mix of songs — jump right in.",
    ),
    QuizSourceType.artist => (
      title: 'Artist Quiz',
      subtitle: 'Search an artist to test how well you know their catalog.',
    ),
    QuizSourceType.genre => (
      title: 'Genre Quiz',
      subtitle: 'Pick a genre and guess its songs.',
    ),
    QuizSourceType.playlist => (
      title: 'Playlist Quiz',
      subtitle: 'Paste a playlist link and guess it track by track.',
    ),
    QuizSourceType.custom => (title: 'Custom Quiz', subtitle: 'Build your own quiz.'),
    QuizSourceType.pack => (title: 'Quiz Pack', subtitle: 'A curated, themed quiz.'),
    QuizSourceType.daily => (title: 'Daily Challenge', subtitle: 'One shared quiz for everyone today.'),
  };
}

class _RandomModeCard extends StatelessWidget {
  const _RandomModeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.lgRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryVariant],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const EqualizerBars(color: Colors.black, height: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'No setup needed — just pick a difficulty and question count below.',
              style: AppTypography.bodyMedium.copyWith(color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _ArtistModeSection extends StatelessWidget {
  const _ArtistModeSection({
    required this.controller,
    required this.onQueryChanged,
    required this.isSearching,
    required this.results,
    required this.selected,
    required this.onSelect,
  });

  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final bool isSearching;
  final List<ArtistSearchResult> results;
  final ArtistSearchResult? selected;
  final ValueChanged<ArtistSearchResult?> onSelect;

  @override
  Widget build(BuildContext context) {
    if (selected != null) {
      return _SelectedCard(title: selected!.name, subtitle: selected!.genre, onClear: () => onSelect(null));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          controller: controller,
          label: 'Search an artist',
          hint: 'e.g. Coldplay',
          prefixIcon: Icons.search,
          onChanged: onQueryChanged,
        ),
        if (isSearching)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Center(child: AppLoader()),
          )
        else if (results.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          for (final (i, artist) in results.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.xs),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              onTap: () => onSelect(artist),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.secondary.withValues(alpha: 0.18),
                    child: const Icon(Icons.person, color: AppColors.secondary, size: 18),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(artist.name, style: AppTypography.bodyLarge),
                        if (artist.genre != null)
                          Text(artist.genre!, style: AppTypography.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: (40 * i).ms, duration: 200.ms).slideY(begin: 0.08, end: 0),
          ],
        ],
      ],
    );
  }
}

class _GenreModeSection extends StatelessWidget {
  const _GenreModeSection({
    required this.isLoading,
    required this.genres,
    required this.selected,
    required this.onSelect,
  });

  final bool isLoading;
  final List<Genre> genres;
  final Genre? selected;
  final ValueChanged<Genre?> onSelect;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: List.generate(
          6,
          (_) => const ShimmerPlaceholder(
            height: 36,
            width: 92,
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.full)),
          ),
        ),
      );
    }
    if (genres.isEmpty) {
      return const AppEmptyState(
        icon: Icons.category_outlined,
        message: "Couldn't load genres right now.",
      );
    }
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final (i, genre) in genres.indexed)
          _GenreChip(
                genre: genre,
                selected: genre.name == selected?.name,
                onTap: () => onSelect(genre.name == selected?.name ? null : genre),
              )
              .animate()
              .fadeIn(delay: (25 * i).ms, duration: 220.ms)
              .scaleXY(begin: 0.85, end: 1, curve: Curves.easeOut),
      ],
    );
  }
}

class _GenreChip extends StatelessWidget {
  const _GenreChip({required this.genre, required this.selected, required this.onTap});

  final Genre genre;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.16) : colors.surface,
          borderRadius: AppRadius.fullRadius,
          border: Border.all(color: selected ? AppColors.primary : colors.divider, width: 1.5),
        ),
        child: Text(
          genre.name,
          style: AppTypography.bodyMedium.copyWith(
            color: selected ? AppColors.primary : colors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _PlaylistModeSection extends StatelessWidget {
  const _PlaylistModeSection({
    required this.formKey,
    required this.controller,
    required this.isImporting,
    required this.imported,
    required this.onImport,
    required this.onClear,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController controller;
  final bool isImporting;
  final ImportedPlaylist? imported;
  final VoidCallback onImport;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (imported != null) {
      return _SelectedCard(
        title: imported!.name,
        subtitle: '${imported!.songs.length} songs imported',
        onClear: onClear,
      );
    }
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            controller: controller,
            label: 'Playlist link',
            hint: 'Paste a Deezer playlist URL',
            prefixIcon: Icons.link,
            keyboardType: TextInputType.url,
            validator: Validators.playlistUrl,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Import playlist',
            variant: AppButtonVariant.outline,
            isLoading: isImporting,
            onPressed: onImport,
          ),
        ],
      ),
    );
  }
}

/// Shared "you picked this" confirmation card for artist/genre/playlist mode,
/// with a clear (x) action to change the selection.
class _SelectedCard extends StatelessWidget {
  const _SelectedCard({required this.title, this.subtitle, required this.onClear});

  final String title;
  final String? subtitle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: Color.alphaBlend(AppColors.primary.withValues(alpha: 0.1), context.colors.surface),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.bodyLarge),
                if (subtitle != null) Text(subtitle!, style: AppTypography.caption),
              ],
            ),
          ),
          IconButton(onPressed: onClear, icon: const Icon(Icons.close)),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).scaleXY(begin: 0.97, end: 1, curve: Curves.easeOut);
  }
}

class _DifficultySelector extends StatelessWidget {
  const _DifficultySelector({required this.value, required this.onChanged});

  final QuizDifficulty value;
  final ValueChanged<QuizDifficulty> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, d) in QuizDifficulty.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _DifficultyChip(difficulty: d, selected: d == value, onTap: () => onChanged(d)),
          ),
        ],
      ],
    );
  }
}

class _DifficultyChip extends StatelessWidget {
  const _DifficultyChip({required this.difficulty, required this.selected, required this.onTap});

  final QuizDifficulty difficulty;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.16) : colors.surface,
          borderRadius: AppRadius.mdRadius,
          border: Border.all(color: selected ? AppColors.primary : colors.divider, width: 1.5),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.16), blurRadius: 10)]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _icon(difficulty),
              size: 18,
              color: selected ? AppColors.primary : colors.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              _label(difficulty),
              style: AppTypography.label.copyWith(
                color: selected ? AppColors.primary : colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _icon(QuizDifficulty d) => switch (d) {
    QuizDifficulty.easy => Icons.sentiment_satisfied_alt,
    QuizDifficulty.medium => Icons.bolt,
    QuizDifficulty.hard => Icons.local_fire_department,
    QuizDifficulty.mixed => Icons.shuffle,
  };

  String _label(QuizDifficulty d) => switch (d) {
    QuizDifficulty.easy => 'Easy',
    QuizDifficulty.medium => 'Medium',
    QuizDifficulty.hard => 'Hard',
    QuizDifficulty.mixed => 'Mixed',
  };
}

class _QuestionCountStepper extends StatelessWidget {
  const _QuestionCountStepper({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  static const _min = 5;
  static const _max = 30;
  static const _step = 5;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: value > _min ? () => onChanged(value - _step) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$value questions', style: AppTypography.title),
          IconButton(
            onPressed: value < _max ? () => onChanged(value + _step) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
