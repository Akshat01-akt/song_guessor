// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_UserStats _$UserStatsFromJson(Map<String, dynamic> json) => _UserStats(
  gamesPlayed: (json['games_played'] as num).toInt(),
  totalScore: (json['total_score'] as num).toInt(),
  correctAnswers: (json['correct_answers'] as num).toInt(),
  wrongAnswers: (json['wrong_answers'] as num).toInt(),
  accuracy: (json['accuracy'] as num).toDouble(),
  bestStreak: (json['best_streak'] as num).toInt(),
  dayStreak: (json['day_streak'] as num).toInt(),
  globalRank: (json['global_rank'] as num?)?.toInt(),
  weeklyPoints: (json['weekly_points'] as num).toInt(),
  tier: TierInfo.fromJson(json['tier'] as Map<String, dynamic>),
  modes: (json['modes'] as List<dynamic>)
      .map((e) => ModeStats.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$UserStatsToJson(_UserStats instance) =>
    <String, dynamic>{
      'games_played': instance.gamesPlayed,
      'total_score': instance.totalScore,
      'correct_answers': instance.correctAnswers,
      'wrong_answers': instance.wrongAnswers,
      'accuracy': instance.accuracy,
      'best_streak': instance.bestStreak,
      'day_streak': instance.dayStreak,
      'global_rank': instance.globalRank,
      'weekly_points': instance.weeklyPoints,
      'tier': instance.tier,
      'modes': instance.modes,
    };

_ModeStats _$ModeStatsFromJson(Map<String, dynamic> json) => _ModeStats(
  gameMode: $enumDecode(_$GameModeEnumMap, json['game_mode']),
  gamesPlayed: (json['games_played'] as num).toInt(),
  totalScore: (json['total_score'] as num).toInt(),
  bestScore: (json['best_score'] as num).toInt(),
  accuracy: (json['accuracy'] as num).toDouble(),
);

Map<String, dynamic> _$ModeStatsToJson(_ModeStats instance) =>
    <String, dynamic>{
      'game_mode': _$GameModeEnumMap[instance.gameMode]!,
      'games_played': instance.gamesPlayed,
      'total_score': instance.totalScore,
      'best_score': instance.bestScore,
      'accuracy': instance.accuracy,
    };

const _$GameModeEnumMap = {
  GameMode.classic: 'classic',
  GameMode.speed: 'speed',
  GameMode.progressive: 'progressive',
  GameMode.artistGuess: 'artist_guess',
  GameMode.albumGuess: 'album_guess',
  GameMode.streak: 'streak',
  GameMode.lives: 'lives',
};

_QuizHistoryItem _$QuizHistoryItemFromJson(Map<String, dynamic> json) =>
    _QuizHistoryItem(
      sessionId: json['session_id'] as String,
      quizName: json['quiz_name'] as String?,
      sourceType: $enumDecode(_$QuizSourceTypeEnumMap, json['source_type']),
      gameMode:
          $enumDecodeNullable(_$GameModeEnumMap, json['game_mode']) ??
          GameMode.classic,
      difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
      score: (json['score'] as num).toInt(),
      correctAnswers: (json['correct_answers'] as num).toInt(),
      wrongAnswers: (json['wrong_answers'] as num).toInt(),
      bestStreak: (json['best_streak'] as num).toInt(),
      completedAt: DateTime.parse(json['completed_at'] as String),
    );

Map<String, dynamic> _$QuizHistoryItemToJson(_QuizHistoryItem instance) =>
    <String, dynamic>{
      'session_id': instance.sessionId,
      'quiz_name': instance.quizName,
      'source_type': _$QuizSourceTypeEnumMap[instance.sourceType]!,
      'game_mode': _$GameModeEnumMap[instance.gameMode]!,
      'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
      'score': instance.score,
      'correct_answers': instance.correctAnswers,
      'wrong_answers': instance.wrongAnswers,
      'best_streak': instance.bestStreak,
      'completed_at': instance.completedAt.toIso8601String(),
    };

const _$QuizSourceTypeEnumMap = {
  QuizSourceType.random: 'random',
  QuizSourceType.artist: 'artist',
  QuizSourceType.genre: 'genre',
  QuizSourceType.playlist: 'playlist',
  QuizSourceType.custom: 'custom',
  QuizSourceType.pack: 'pack',
  QuizSourceType.daily: 'daily',
};

const _$QuizDifficultyEnumMap = {
  QuizDifficulty.easy: 'easy',
  QuizDifficulty.medium: 'medium',
  QuizDifficulty.hard: 'hard',
  QuizDifficulty.mixed: 'mixed',
};
