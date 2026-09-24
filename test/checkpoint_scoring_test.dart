import 'package:flutter_test/flutter_test.dart';
import 'package:song_guessor/features/quiz/domain/checkpoint_scoring.dart';
import 'package:song_guessor/features/quiz/domain/models/quiz_models.dart';

/// Expected values are what the backend actually awarded for the same
/// inputs (medium difficulty, no streak) — the client readout must agree.
void main() {
  int points(GameMode mode, int ms, {int streak = 0}) => CheckpointScoring.previewPoints(
    difficulty: 'medium',
    clipStartOffsetMs: 5000,
    elapsedMs: ms,
    currentStreak: streak,
    gameMode: mode,
  );

  test('classic, artist/album guess, streak and lives use the 3-12s levels', () {
    for (final mode in [GameMode.classic, GameMode.artistGuess, GameMode.albumGuess, GameMode.lives]) {
      expect(CheckpointScoring.levelsFor(mode), [3000, 5000, 7000, 9000, 12000]);
    }
    expect(points(GameMode.classic, 3000), 150);
  });

  test('speed scores real guess time within a 10s limit', () {
    expect(CheckpointScoring.levelsFor(GameMode.speed), [10000]);
    expect(CheckpointScoring.guessLimitFor(GameMode.speed), const Duration(seconds: 10));
    expect(points(GameMode.speed, 1500), 225);
    expect(points(GameMode.speed, 9000), 75);
    expect(points(GameMode.speed, 10001), 0);
  });

  test('progressive uses 0.5-8s stages worth 3x down to 1x', () {
    expect(CheckpointScoring.levelsFor(GameMode.progressive), [500, 1000, 2000, 4000, 8000]);
    expect(points(GameMode.progressive, 500), 450);
    expect(points(GameMode.progressive, 8000), 150);
  });

  test('streak mode adds a bonus when the streak reaches a milestone', () {
    // answer that makes it 3 in a row: 150 x 1.1 (streak of 2) + 50 bonus
    expect(points(GameMode.streak, 3000, streak: 2), 165 + 50);
    // not a milestone
    expect(points(GameMode.streak, 3000, streak: 3), 180);
    // other modes never get the bonus
    expect(points(GameMode.classic, 3000, streak: 2), 165);
  });

  test('GameMode wire names match the backend', () {
    expect(GameMode.artistGuess.apiName, 'artist_guess');
    expect(GameMode.albumGuess.apiName, 'album_guess');
    expect(GameMode.streak.apiName, 'streak');
    expect(GameMode.streak.isEndless && GameMode.lives.isEndless, isTrue);
    expect(GameMode.classic.isEndless, isFalse);
  });
}
