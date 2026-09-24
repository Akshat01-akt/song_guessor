import 'package:freezed_annotation/freezed_annotation.dart';

part 'leaderboard_models.freezed.dart';
part 'leaderboard_models.g.dart';

/// Mirrors backend leaderboard_service.TIERS, lowest first. Thresholds live
/// only on the backend — see [TierInfo].
enum RankTier { bronze, silver, gold, platinum, diamond, legend }

/// Mirrors backend leaderboard_service.Period.
enum LeaderboardPeriod {
  @JsonValue('all_time')
  allTime,
  weekly,
  monthly,
}

/// A player's tier and how far it is to the next one.
@freezed
abstract class TierInfo with _$TierInfo {
  const factory TierInfo({
    required RankTier name,
    required int minPoints,

    /// Null once the player is in the top tier.
    RankTier? nextName,
    int? nextMinPoints,
  }) = _TierInfo;

  factory TierInfo.fromJson(Map<String, dynamic> json) => _$TierInfoFromJson(json);
}

@freezed
abstract class LeaderboardEntry with _$LeaderboardEntry {
  const factory LeaderboardEntry({
    required int rank,
    required String userId,
    required String username,
    String? avatarUrl,

    /// Points on this board (mode + period).
    required int points,

    /// From all-time points across every mode, regardless of this board.
    required RankTier tier,
  }) = _LeaderboardEntry;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) => _$LeaderboardEntryFromJson(json);
}

/// One leaderboard (mode + period) — backend `GET /leaderboards`.
@freezed
abstract class LeaderboardPage with _$LeaderboardPage {
  const factory LeaderboardPage({
    required int totalPlayers,
    required List<LeaderboardEntry> entries,

    /// Null until the player has scored on this board.
    int? myRank,
    required int myPoints,
    required RankTier myTier,
  }) = _LeaderboardPage;

  factory LeaderboardPage.fromJson(Map<String, dynamic> json) => _$LeaderboardPageFromJson(json);
}
