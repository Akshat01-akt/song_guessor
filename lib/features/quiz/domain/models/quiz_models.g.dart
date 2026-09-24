// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quiz_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuizOption _$QuizOptionFromJson(Map<String, dynamic> json) => _QuizOption(
  id: json['id'] as String,
  title: json['title'] as String,
  artistName: json['artist_name'] as String?,
  album: json['album'] as String?,
  artworkUrl: json['artwork_url'] as String?,
);

Map<String, dynamic> _$QuizOptionToJson(_QuizOption instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'artist_name': instance.artistName,
      'album': instance.album,
      'artwork_url': instance.artworkUrl,
    };

_QuizQuestion _$QuizQuestionFromJson(Map<String, dynamic> json) =>
    _QuizQuestion(
      id: json['id'] as String,
      position: (json['position'] as num).toInt(),
      clipPreviewUrl: json['clip_preview_url'] as String,
      clipStartOffsetMs: (json['clip_start_offset_ms'] as num).toInt(),
      options: (json['options'] as List<dynamic>)
          .map((e) => QuizOption.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$QuizQuestionToJson(_QuizQuestion instance) =>
    <String, dynamic>{
      'id': instance.id,
      'position': instance.position,
      'clip_preview_url': instance.clipPreviewUrl,
      'clip_start_offset_ms': instance.clipStartOffsetMs,
      'options': instance.options,
    };

_Quiz _$QuizFromJson(Map<String, dynamic> json) => _Quiz(
  id: json['id'] as String,
  name: json['name'] as String?,
  sourceType: $enumDecode(_$QuizSourceTypeEnumMap, json['source_type']),
  difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
  gameMode:
      $enumDecodeNullable(_$GameModeEnumMap, json['game_mode']) ??
      GameMode.classic,
  questionCount: (json['question_count'] as num).toInt(),
  questions: (json['questions'] as List<dynamic>)
      .map((e) => QuizQuestion.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$QuizToJson(_Quiz instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'source_type': _$QuizSourceTypeEnumMap[instance.sourceType]!,
  'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
  'game_mode': _$GameModeEnumMap[instance.gameMode]!,
  'question_count': instance.questionCount,
  'questions': instance.questions,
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

const _$GameModeEnumMap = {
  GameMode.classic: 'classic',
  GameMode.speed: 'speed',
  GameMode.progressive: 'progressive',
  GameMode.artistGuess: 'artist_guess',
  GameMode.albumGuess: 'album_guess',
  GameMode.streak: 'streak',
  GameMode.lives: 'lives',
};

_QuizSession _$QuizSessionFromJson(Map<String, dynamic> json) => _QuizSession(
  id: json['id'] as String,
  quizId: json['quiz_id'] as String,
  score: (json['score'] as num).toInt(),
  correctAnswers: (json['correct_answers'] as num).toInt(),
  wrongAnswers: (json['wrong_answers'] as num).toInt(),
  bestStreak: (json['best_streak'] as num).toInt(),
  startedAt: DateTime.parse(json['started_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
);

Map<String, dynamic> _$QuizSessionToJson(_QuizSession instance) =>
    <String, dynamic>{
      'id': instance.id,
      'quiz_id': instance.quizId,
      'score': instance.score,
      'correct_answers': instance.correctAnswers,
      'wrong_answers': instance.wrongAnswers,
      'best_streak': instance.bestStreak,
      'started_at': instance.startedAt.toIso8601String(),
      'completed_at': instance.completedAt?.toIso8601String(),
    };

_AnswerResult _$AnswerResultFromJson(Map<String, dynamic> json) =>
    _AnswerResult(
      isCorrect: json['is_correct'] as bool,
      correctSongId: json['correct_song_id'] as String,
      tier: (json['tier'] as num?)?.toInt(),
      pointsAwarded: (json['points_awarded'] as num).toInt(),
      currentStreak: (json['current_streak'] as num).toInt(),
      sessionScore: (json['session_score'] as num).toInt(),
      gameOver: json['game_over'] as bool? ?? false,
    );

Map<String, dynamic> _$AnswerResultToJson(_AnswerResult instance) =>
    <String, dynamic>{
      'is_correct': instance.isCorrect,
      'correct_song_id': instance.correctSongId,
      'tier': instance.tier,
      'points_awarded': instance.pointsAwarded,
      'current_streak': instance.currentStreak,
      'session_score': instance.sessionScore,
      'game_over': instance.gameOver,
    };
