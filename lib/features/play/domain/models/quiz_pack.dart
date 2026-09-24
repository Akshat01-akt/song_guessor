import 'package:freezed_annotation/freezed_annotation.dart';
import '../../../quiz/domain/models/quiz_models.dart';

part 'quiz_pack.freezed.dart';
part 'quiz_pack.g.dart';

/// A curated, themed quiz on the Play tab — backend `GET /quiz-packs`.
/// Each play generates a fresh quiz, so the songs vary between plays.
@freezed
abstract class QuizPack with _$QuizPack {
  const factory QuizPack({
    required String id,
    required String title,
    required QuizDifficulty difficulty,
    required int questionCount,

    /// Key the card maps to an icon (see PlayTab); unknown keys fall back
    /// to a generic music icon.
    required String icon,

    /// `"#RRGGBB"`.
    required String accentColor,
    required int timesPlayed,
    int? bestScore,
  }) = _QuizPack;

  factory QuizPack.fromJson(Map<String, dynamic> json) => _$QuizPackFromJson(json);
}
