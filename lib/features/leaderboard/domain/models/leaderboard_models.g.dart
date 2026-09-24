// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'leaderboard_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TierInfo _$TierInfoFromJson(Map<String, dynamic> json) => _TierInfo(
  name: $enumDecode(_$RankTierEnumMap, json['name']),
  minPoints: (json['min_points'] as num).toInt(),
  nextName: $enumDecodeNullable(_$RankTierEnumMap, json['next_name']),
  nextMinPoints: (json['next_min_points'] as num?)?.toInt(),
);

Map<String, dynamic> _$TierInfoToJson(_TierInfo instance) => <String, dynamic>{
  'name': _$RankTierEnumMap[instance.name]!,
  'min_points': instance.minPoints,
  'next_name': _$RankTierEnumMap[instance.nextName],
  'next_min_points': instance.nextMinPoints,
};

const _$RankTierEnumMap = {
  RankTier.bronze: 'bronze',
  RankTier.silver: 'silver',
  RankTier.gold: 'gold',
  RankTier.platinum: 'platinum',
  RankTier.diamond: 'diamond',
  RankTier.legend: 'legend',
};

_LeaderboardEntry _$LeaderboardEntryFromJson(Map<String, dynamic> json) =>
    _LeaderboardEntry(
      rank: (json['rank'] as num).toInt(),
      userId: json['user_id'] as String,
      username: json['username'] as String,
      avatarUrl: json['avatar_url'] as String?,
      points: (json['points'] as num).toInt(),
      tier: $enumDecode(_$RankTierEnumMap, json['tier']),
    );

Map<String, dynamic> _$LeaderboardEntryToJson(_LeaderboardEntry instance) =>
    <String, dynamic>{
      'rank': instance.rank,
      'user_id': instance.userId,
      'username': instance.username,
      'avatar_url': instance.avatarUrl,
      'points': instance.points,
      'tier': _$RankTierEnumMap[instance.tier]!,
    };

_LeaderboardPage _$LeaderboardPageFromJson(Map<String, dynamic> json) =>
    _LeaderboardPage(
      totalPlayers: (json['total_players'] as num).toInt(),
      entries: (json['entries'] as List<dynamic>)
          .map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      myRank: (json['my_rank'] as num?)?.toInt(),
      myPoints: (json['my_points'] as num).toInt(),
      myTier: $enumDecode(_$RankTierEnumMap, json['my_tier']),
    );

Map<String, dynamic> _$LeaderboardPageToJson(_LeaderboardPage instance) =>
    <String, dynamic>{
      'total_players': instance.totalPlayers,
      'entries': instance.entries,
      'my_rank': instance.myRank,
      'my_points': instance.myPoints,
      'my_tier': _$RankTierEnumMap[instance.myTier]!,
    };
