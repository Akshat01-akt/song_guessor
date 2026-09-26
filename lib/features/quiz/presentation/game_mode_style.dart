import 'package:flutter/material.dart';
import '../../../app/theme/theme.dart';
import '../domain/models/quiz_models.dart';

/// Icon, accent color, name and one-line rules for each game mode — shared
/// by the Play tab, quiz setup, leaderboard filter and profile breakdown.
extension GameModeStyle on GameMode {
  IconData get icon => switch (this) {
    GameMode.classic => Icons.music_note_rounded,
    GameMode.speed => Icons.bolt_rounded,
    GameMode.progressive => Icons.stairs_rounded,
    GameMode.artistGuess => Icons.mic,
    GameMode.albumGuess => Icons.album_rounded,
    GameMode.streak => Icons.local_fire_department,
    GameMode.lives => Icons.favorite_rounded,
  };

  Color get color => switch (this) {
    GameMode.classic => AppColors.primary,
    GameMode.speed => AppColors.scoreGold,
    GameMode.progressive => AppColors.info,
    GameMode.artistGuess => AppColors.secondary,
    GameMode.albumGuess => const Color(0xFF79A3A0),
    GameMode.streak => AppColors.streakFlame,
    GameMode.lives => AppColors.error,
  };

  String get displayName => switch (this) {
    GameMode.classic => 'Classic',
    GameMode.speed => 'Speed Guess',
    GameMode.progressive => 'Progressive Reveal',
    GameMode.artistGuess => 'Guess the Artist',
    GameMode.albumGuess => 'Guess the Album',
    GameMode.streak => 'Streak',
    GameMode.lives => 'Lives',
  };

  String get tagline => switch (this) {
    GameMode.classic => 'Unlock longer clips for fewer points',
    GameMode.speed => '10 seconds — faster means more points',
    GameMode.progressive => 'Half a second, then more… guess early',
    GameMode.artistGuess => 'Name who sings it',
    GameMode.albumGuess => 'Which album is it from?',
    GameMode.streak => 'One wrong answer ends it',
    GameMode.lives => 'Three lives — how far can you go?',
  };
}
