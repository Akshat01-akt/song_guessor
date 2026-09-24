// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quiz_pack.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_QuizPack _$QuizPackFromJson(Map<String, dynamic> json) => _QuizPack(
  id: json['id'] as String,
  title: json['title'] as String,
  difficulty: $enumDecode(_$QuizDifficultyEnumMap, json['difficulty']),
  questionCount: (json['question_count'] as num).toInt(),
  icon: json['icon'] as String,
  accentColor: json['accent_color'] as String,
  timesPlayed: (json['times_played'] as num).toInt(),
  bestScore: (json['best_score'] as num?)?.toInt(),
);

Map<String, dynamic> _$QuizPackToJson(_QuizPack instance) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'difficulty': _$QuizDifficultyEnumMap[instance.difficulty]!,
  'question_count': instance.questionCount,
  'icon': instance.icon,
  'accent_color': instance.accentColor,
  'times_played': instance.timesPlayed,
  'best_score': instance.bestScore,
};

const _$QuizDifficultyEnumMap = {
  QuizDifficulty.easy: 'easy',
  QuizDifficulty.medium: 'medium',
  QuizDifficulty.hard: 'hard',
  QuizDifficulty.mixed: 'mixed',
};
