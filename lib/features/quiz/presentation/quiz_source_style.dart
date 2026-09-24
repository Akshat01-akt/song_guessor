import 'package:flutter/material.dart';
import '../../../app/theme/theme.dart';
import '../domain/models/quiz_models.dart';

/// Icon, accent color and display name for each quiz mode — shared by the
/// profile history, per-mode stats and leaderboard mode filter so a mode
/// looks the same everywhere.
extension QuizSourceStyle on QuizSourceType {
  IconData get icon => switch (this) {
    QuizSourceType.random => Icons.shuffle_rounded,
    QuizSourceType.artist => Icons.mic,
    QuizSourceType.genre => Icons.headphones,
    QuizSourceType.playlist => Icons.link,
    QuizSourceType.custom => Icons.tune,
    QuizSourceType.pack => Icons.library_music_rounded,
    QuizSourceType.daily => Icons.today_rounded,
  };

  Color get color => switch (this) {
    QuizSourceType.random => AppColors.primary,
    QuizSourceType.artist => AppColors.secondary,
    QuizSourceType.genre => AppColors.info,
    QuizSourceType.playlist => AppColors.warning,
    QuizSourceType.custom => AppColors.scoreGold,
    QuizSourceType.pack => AppColors.streakFlame,
    QuizSourceType.daily => AppColors.scoreGold,
  };

  String get displayName => switch (this) {
    QuizSourceType.random => 'Quick Play',
    QuizSourceType.artist => 'Artist Quiz',
    QuizSourceType.genre => 'Genre Quiz',
    QuizSourceType.playlist => 'Playlist Quiz',
    QuizSourceType.custom => 'Custom Quiz',
    QuizSourceType.pack => 'Quiz Packs',
    QuizSourceType.daily => 'Daily Challenge',
  };
}
