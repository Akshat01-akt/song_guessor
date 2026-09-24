// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'leaderboard_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$TierInfo {

 RankTier get name; int get minPoints;/// Null once the player is in the top tier.
 RankTier? get nextName; int? get nextMinPoints;
/// Create a copy of TierInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TierInfoCopyWith<TierInfo> get copyWith => _$TierInfoCopyWithImpl<TierInfo>(this as TierInfo, _$identity);

  /// Serializes this TierInfo to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TierInfo&&(identical(other.name, name) || other.name == name)&&(identical(other.minPoints, minPoints) || other.minPoints == minPoints)&&(identical(other.nextName, nextName) || other.nextName == nextName)&&(identical(other.nextMinPoints, nextMinPoints) || other.nextMinPoints == nextMinPoints));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,minPoints,nextName,nextMinPoints);

@override
String toString() {
  return 'TierInfo(name: $name, minPoints: $minPoints, nextName: $nextName, nextMinPoints: $nextMinPoints)';
}


}

/// @nodoc
abstract mixin class $TierInfoCopyWith<$Res>  {
  factory $TierInfoCopyWith(TierInfo value, $Res Function(TierInfo) _then) = _$TierInfoCopyWithImpl;
@useResult
$Res call({
 RankTier name, int minPoints, RankTier? nextName, int? nextMinPoints
});




}
/// @nodoc
class _$TierInfoCopyWithImpl<$Res>
    implements $TierInfoCopyWith<$Res> {
  _$TierInfoCopyWithImpl(this._self, this._then);

  final TierInfo _self;
  final $Res Function(TierInfo) _then;

/// Create a copy of TierInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? minPoints = null,Object? nextName = freezed,Object? nextMinPoints = freezed,}) {
  return _then(TierInfo(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as RankTier,minPoints: null == minPoints ? _self.minPoints : minPoints // ignore: cast_nullable_to_non_nullable
as int,nextName: freezed == nextName ? _self.nextName : nextName // ignore: cast_nullable_to_non_nullable
as RankTier?,nextMinPoints: freezed == nextMinPoints ? _self.nextMinPoints : nextMinPoints // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [TierInfo].
extension TierInfoPatterns on TierInfo {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TierInfo value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TierInfo() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TierInfo value)  $default,){
final _that = this;
switch (_that) {
case _TierInfo():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TierInfo value)?  $default,){
final _that = this;
switch (_that) {
case _TierInfo() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( RankTier name,  int minPoints,  RankTier? nextName,  int? nextMinPoints)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TierInfo() when $default != null:
return $default(_that.name,_that.minPoints,_that.nextName,_that.nextMinPoints);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( RankTier name,  int minPoints,  RankTier? nextName,  int? nextMinPoints)  $default,) {final _that = this;
switch (_that) {
case _TierInfo():
return $default(_that.name,_that.minPoints,_that.nextName,_that.nextMinPoints);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( RankTier name,  int minPoints,  RankTier? nextName,  int? nextMinPoints)?  $default,) {final _that = this;
switch (_that) {
case _TierInfo() when $default != null:
return $default(_that.name,_that.minPoints,_that.nextName,_that.nextMinPoints);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TierInfo implements TierInfo {
  const _TierInfo({required this.name, required this.minPoints, this.nextName, this.nextMinPoints});
  factory _TierInfo.fromJson(Map<String, dynamic> json) => _$TierInfoFromJson(json);

@override final  RankTier name;
@override final  int minPoints;
/// Null once the player is in the top tier.
@override final  RankTier? nextName;
@override final  int? nextMinPoints;

/// Create a copy of TierInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TierInfoCopyWith<_TierInfo> get copyWith => __$TierInfoCopyWithImpl<_TierInfo>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TierInfoToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TierInfo&&(identical(other.name, name) || other.name == name)&&(identical(other.minPoints, minPoints) || other.minPoints == minPoints)&&(identical(other.nextName, nextName) || other.nextName == nextName)&&(identical(other.nextMinPoints, nextMinPoints) || other.nextMinPoints == nextMinPoints));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,minPoints,nextName,nextMinPoints);

@override
String toString() {
  return 'TierInfo(name: $name, minPoints: $minPoints, nextName: $nextName, nextMinPoints: $nextMinPoints)';
}


}

/// @nodoc
abstract mixin class _$TierInfoCopyWith<$Res> implements $TierInfoCopyWith<$Res> {
  factory _$TierInfoCopyWith(_TierInfo value, $Res Function(_TierInfo) _then) = __$TierInfoCopyWithImpl;
@override @useResult
$Res call({
 RankTier name, int minPoints, RankTier? nextName, int? nextMinPoints
});




}
/// @nodoc
class __$TierInfoCopyWithImpl<$Res>
    implements _$TierInfoCopyWith<$Res> {
  __$TierInfoCopyWithImpl(this._self, this._then);

  final _TierInfo _self;
  final $Res Function(_TierInfo) _then;

/// Create a copy of TierInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? minPoints = null,Object? nextName = freezed,Object? nextMinPoints = freezed,}) {
  return _then(_TierInfo(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as RankTier,minPoints: null == minPoints ? _self.minPoints : minPoints // ignore: cast_nullable_to_non_nullable
as int,nextName: freezed == nextName ? _self.nextName : nextName // ignore: cast_nullable_to_non_nullable
as RankTier?,nextMinPoints: freezed == nextMinPoints ? _self.nextMinPoints : nextMinPoints // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$LeaderboardEntry {

 int get rank; String get userId; String get username; String? get avatarUrl;/// Points on this board (mode + period).
 int get points;/// From all-time points across every mode, regardless of this board.
 RankTier get tier;
/// Create a copy of LeaderboardEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LeaderboardEntryCopyWith<LeaderboardEntry> get copyWith => _$LeaderboardEntryCopyWithImpl<LeaderboardEntry>(this as LeaderboardEntry, _$identity);

  /// Serializes this LeaderboardEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LeaderboardEntry&&(identical(other.rank, rank) || other.rank == rank)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.username, username) || other.username == username)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.points, points) || other.points == points)&&(identical(other.tier, tier) || other.tier == tier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rank,userId,username,avatarUrl,points,tier);

@override
String toString() {
  return 'LeaderboardEntry(rank: $rank, userId: $userId, username: $username, avatarUrl: $avatarUrl, points: $points, tier: $tier)';
}


}

/// @nodoc
abstract mixin class $LeaderboardEntryCopyWith<$Res>  {
  factory $LeaderboardEntryCopyWith(LeaderboardEntry value, $Res Function(LeaderboardEntry) _then) = _$LeaderboardEntryCopyWithImpl;
@useResult
$Res call({
 int rank, String userId, String username, String? avatarUrl, int points, RankTier tier
});




}
/// @nodoc
class _$LeaderboardEntryCopyWithImpl<$Res>
    implements $LeaderboardEntryCopyWith<$Res> {
  _$LeaderboardEntryCopyWithImpl(this._self, this._then);

  final LeaderboardEntry _self;
  final $Res Function(LeaderboardEntry) _then;

/// Create a copy of LeaderboardEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rank = null,Object? userId = null,Object? username = null,Object? avatarUrl = freezed,Object? points = null,Object? tier = null,}) {
  return _then(LeaderboardEntry(
rank: null == rank ? _self.rank : rank // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as RankTier,
  ));
}

}


/// Adds pattern-matching-related methods to [LeaderboardEntry].
extension LeaderboardEntryPatterns on LeaderboardEntry {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LeaderboardEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LeaderboardEntry() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LeaderboardEntry value)  $default,){
final _that = this;
switch (_that) {
case _LeaderboardEntry():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LeaderboardEntry value)?  $default,){
final _that = this;
switch (_that) {
case _LeaderboardEntry() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int rank,  String userId,  String username,  String? avatarUrl,  int points,  RankTier tier)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LeaderboardEntry() when $default != null:
return $default(_that.rank,_that.userId,_that.username,_that.avatarUrl,_that.points,_that.tier);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int rank,  String userId,  String username,  String? avatarUrl,  int points,  RankTier tier)  $default,) {final _that = this;
switch (_that) {
case _LeaderboardEntry():
return $default(_that.rank,_that.userId,_that.username,_that.avatarUrl,_that.points,_that.tier);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int rank,  String userId,  String username,  String? avatarUrl,  int points,  RankTier tier)?  $default,) {final _that = this;
switch (_that) {
case _LeaderboardEntry() when $default != null:
return $default(_that.rank,_that.userId,_that.username,_that.avatarUrl,_that.points,_that.tier);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LeaderboardEntry implements LeaderboardEntry {
  const _LeaderboardEntry({required this.rank, required this.userId, required this.username, this.avatarUrl, required this.points, required this.tier});
  factory _LeaderboardEntry.fromJson(Map<String, dynamic> json) => _$LeaderboardEntryFromJson(json);

@override final  int rank;
@override final  String userId;
@override final  String username;
@override final  String? avatarUrl;
/// Points on this board (mode + period).
@override final  int points;
/// From all-time points across every mode, regardless of this board.
@override final  RankTier tier;

/// Create a copy of LeaderboardEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LeaderboardEntryCopyWith<_LeaderboardEntry> get copyWith => __$LeaderboardEntryCopyWithImpl<_LeaderboardEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LeaderboardEntryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LeaderboardEntry&&(identical(other.rank, rank) || other.rank == rank)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.username, username) || other.username == username)&&(identical(other.avatarUrl, avatarUrl) || other.avatarUrl == avatarUrl)&&(identical(other.points, points) || other.points == points)&&(identical(other.tier, tier) || other.tier == tier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,rank,userId,username,avatarUrl,points,tier);

@override
String toString() {
  return 'LeaderboardEntry(rank: $rank, userId: $userId, username: $username, avatarUrl: $avatarUrl, points: $points, tier: $tier)';
}


}

/// @nodoc
abstract mixin class _$LeaderboardEntryCopyWith<$Res> implements $LeaderboardEntryCopyWith<$Res> {
  factory _$LeaderboardEntryCopyWith(_LeaderboardEntry value, $Res Function(_LeaderboardEntry) _then) = __$LeaderboardEntryCopyWithImpl;
@override @useResult
$Res call({
 int rank, String userId, String username, String? avatarUrl, int points, RankTier tier
});




}
/// @nodoc
class __$LeaderboardEntryCopyWithImpl<$Res>
    implements _$LeaderboardEntryCopyWith<$Res> {
  __$LeaderboardEntryCopyWithImpl(this._self, this._then);

  final _LeaderboardEntry _self;
  final $Res Function(_LeaderboardEntry) _then;

/// Create a copy of LeaderboardEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rank = null,Object? userId = null,Object? username = null,Object? avatarUrl = freezed,Object? points = null,Object? tier = null,}) {
  return _then(_LeaderboardEntry(
rank: null == rank ? _self.rank : rank // ignore: cast_nullable_to_non_nullable
as int,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,avatarUrl: freezed == avatarUrl ? _self.avatarUrl : avatarUrl // ignore: cast_nullable_to_non_nullable
as String?,points: null == points ? _self.points : points // ignore: cast_nullable_to_non_nullable
as int,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as RankTier,
  ));
}


}


/// @nodoc
mixin _$LeaderboardPage {

 int get totalPlayers; List<LeaderboardEntry> get entries;/// Null until the player has scored on this board.
 int? get myRank; int get myPoints; RankTier get myTier;
/// Create a copy of LeaderboardPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LeaderboardPageCopyWith<LeaderboardPage> get copyWith => _$LeaderboardPageCopyWithImpl<LeaderboardPage>(this as LeaderboardPage, _$identity);

  /// Serializes this LeaderboardPage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LeaderboardPage&&(identical(other.totalPlayers, totalPlayers) || other.totalPlayers == totalPlayers)&&const DeepCollectionEquality().equals(other.entries, entries)&&(identical(other.myRank, myRank) || other.myRank == myRank)&&(identical(other.myPoints, myPoints) || other.myPoints == myPoints)&&(identical(other.myTier, myTier) || other.myTier == myTier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,totalPlayers,const DeepCollectionEquality().hash(entries),myRank,myPoints,myTier);

@override
String toString() {
  return 'LeaderboardPage(totalPlayers: $totalPlayers, entries: $entries, myRank: $myRank, myPoints: $myPoints, myTier: $myTier)';
}


}

/// @nodoc
abstract mixin class $LeaderboardPageCopyWith<$Res>  {
  factory $LeaderboardPageCopyWith(LeaderboardPage value, $Res Function(LeaderboardPage) _then) = _$LeaderboardPageCopyWithImpl;
@useResult
$Res call({
 int totalPlayers, List<LeaderboardEntry> entries, int? myRank, int myPoints, RankTier myTier
});




}
/// @nodoc
class _$LeaderboardPageCopyWithImpl<$Res>
    implements $LeaderboardPageCopyWith<$Res> {
  _$LeaderboardPageCopyWithImpl(this._self, this._then);

  final LeaderboardPage _self;
  final $Res Function(LeaderboardPage) _then;

/// Create a copy of LeaderboardPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? totalPlayers = null,Object? entries = null,Object? myRank = freezed,Object? myPoints = null,Object? myTier = null,}) {
  return _then(LeaderboardPage(
totalPlayers: null == totalPlayers ? _self.totalPlayers : totalPlayers // ignore: cast_nullable_to_non_nullable
as int,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<LeaderboardEntry>,myRank: freezed == myRank ? _self.myRank : myRank // ignore: cast_nullable_to_non_nullable
as int?,myPoints: null == myPoints ? _self.myPoints : myPoints // ignore: cast_nullable_to_non_nullable
as int,myTier: null == myTier ? _self.myTier : myTier // ignore: cast_nullable_to_non_nullable
as RankTier,
  ));
}

}


/// Adds pattern-matching-related methods to [LeaderboardPage].
extension LeaderboardPagePatterns on LeaderboardPage {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LeaderboardPage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LeaderboardPage() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LeaderboardPage value)  $default,){
final _that = this;
switch (_that) {
case _LeaderboardPage():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LeaderboardPage value)?  $default,){
final _that = this;
switch (_that) {
case _LeaderboardPage() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int totalPlayers,  List<LeaderboardEntry> entries,  int? myRank,  int myPoints,  RankTier myTier)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LeaderboardPage() when $default != null:
return $default(_that.totalPlayers,_that.entries,_that.myRank,_that.myPoints,_that.myTier);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int totalPlayers,  List<LeaderboardEntry> entries,  int? myRank,  int myPoints,  RankTier myTier)  $default,) {final _that = this;
switch (_that) {
case _LeaderboardPage():
return $default(_that.totalPlayers,_that.entries,_that.myRank,_that.myPoints,_that.myTier);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int totalPlayers,  List<LeaderboardEntry> entries,  int? myRank,  int myPoints,  RankTier myTier)?  $default,) {final _that = this;
switch (_that) {
case _LeaderboardPage() when $default != null:
return $default(_that.totalPlayers,_that.entries,_that.myRank,_that.myPoints,_that.myTier);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LeaderboardPage implements LeaderboardPage {
  const _LeaderboardPage({required this.totalPlayers, required  List<LeaderboardEntry> entries, this.myRank, required this.myPoints, required this.myTier}): _entries = entries;
  factory _LeaderboardPage.fromJson(Map<String, dynamic> json) => _$LeaderboardPageFromJson(json);

@override final  int totalPlayers;
 final  List<LeaderboardEntry> _entries;
@override List<LeaderboardEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

/// Null until the player has scored on this board.
@override final  int? myRank;
@override final  int myPoints;
@override final  RankTier myTier;

/// Create a copy of LeaderboardPage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LeaderboardPageCopyWith<_LeaderboardPage> get copyWith => __$LeaderboardPageCopyWithImpl<_LeaderboardPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LeaderboardPageToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LeaderboardPage&&(identical(other.totalPlayers, totalPlayers) || other.totalPlayers == totalPlayers)&&const DeepCollectionEquality().equals(other._entries, _entries)&&(identical(other.myRank, myRank) || other.myRank == myRank)&&(identical(other.myPoints, myPoints) || other.myPoints == myPoints)&&(identical(other.myTier, myTier) || other.myTier == myTier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,totalPlayers,const DeepCollectionEquality().hash(_entries),myRank,myPoints,myTier);

@override
String toString() {
  return 'LeaderboardPage(totalPlayers: $totalPlayers, entries: $entries, myRank: $myRank, myPoints: $myPoints, myTier: $myTier)';
}


}

/// @nodoc
abstract mixin class _$LeaderboardPageCopyWith<$Res> implements $LeaderboardPageCopyWith<$Res> {
  factory _$LeaderboardPageCopyWith(_LeaderboardPage value, $Res Function(_LeaderboardPage) _then) = __$LeaderboardPageCopyWithImpl;
@override @useResult
$Res call({
 int totalPlayers, List<LeaderboardEntry> entries, int? myRank, int myPoints, RankTier myTier
});




}
/// @nodoc
class __$LeaderboardPageCopyWithImpl<$Res>
    implements _$LeaderboardPageCopyWith<$Res> {
  __$LeaderboardPageCopyWithImpl(this._self, this._then);

  final _LeaderboardPage _self;
  final $Res Function(_LeaderboardPage) _then;

/// Create a copy of LeaderboardPage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? totalPlayers = null,Object? entries = null,Object? myRank = freezed,Object? myPoints = null,Object? myTier = null,}) {
  return _then(_LeaderboardPage(
totalPlayers: null == totalPlayers ? _self.totalPlayers : totalPlayers // ignore: cast_nullable_to_non_nullable
as int,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<LeaderboardEntry>,myRank: freezed == myRank ? _self.myRank : myRank // ignore: cast_nullable_to_non_nullable
as int?,myPoints: null == myPoints ? _self.myPoints : myPoints // ignore: cast_nullable_to_non_nullable
as int,myTier: null == myTier ? _self.myTier : myTier // ignore: cast_nullable_to_non_nullable
as RankTier,
  ));
}


}

// dart format on
