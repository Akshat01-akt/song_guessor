// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_challenge.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DailyChallenge _$DailyChallengeFromJson(Map<String, dynamic> json) =>
    _DailyChallenge(
      challengeDate: DateTime.parse(json['challenge_date'] as String),
      quizId: json['quiz_id'] as String,
      questionCount: (json['question_count'] as num).toInt(),
      difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
      resetsAt: DateTime.parse(json['resets_at'] as String),
      status: $enumDecode(_$DailyChallengeStatusEnumMap, json['status']),
      myScore: (json['my_score'] as num?)?.toInt(),
      myRank: (json['my_rank'] as num?)?.toInt(),
      totalPlayers: (json['total_players'] as num).toInt(),
      dailyStreak: (json['daily_streak'] as num).toInt(),
      streakBonus: (json['streak_bonus'] as num).toInt(),
    );

Map<String, dynamic> _$DailyChallengeToJson(_DailyChallenge instance) =>
    <String, dynamic>{
      'challenge_date': instance.challengeDate.toIso8601String(),
      'quiz_id': instance.quizId,
      'question_count': instance.questionCount,
      'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
      'resets_at': instance.resetsAt.toIso8601String(),
      'status': _$DailyChallengeStatusEnumMap[instance.status]!,
      'my_score': instance.myScore,
      'my_rank': instance.myRank,
      'total_players': instance.totalPlayers,
      'daily_streak': instance.dailyStreak,
      'streak_bonus': instance.streakBonus,
    };

const _$QuizDifficultyEnumMap = {
  QuizDifficulty.easy: 'easy',
  QuizDifficulty.medium: 'medium',
  QuizDifficulty.hard: 'hard',
  QuizDifficulty.mixed: 'mixed',
};

const _$DailyChallengeStatusEnumMap = {
  DailyChallengeStatus.available: 'available',
  DailyChallengeStatus.inProgress: 'in_progress',
  DailyChallengeStatus.completed: 'completed',
};
