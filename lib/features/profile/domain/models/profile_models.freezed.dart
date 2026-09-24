// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'profile_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserStats {

 int get gamesPlayed; int get totalScore; int get correctAnswers; int get wrongAnswers; double get accuracy; int get bestStreak; int get dayStreak;/// All-time rank across every mode; null until the first completed quiz.
 int? get globalRank; int get weeklyPoints; TierInfo get tier;/// Only modes with at least one completed quiz, most-played first.
 List<ModeStats> get modes;
/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserStatsCopyWith<UserStats> get copyWith => _$UserStatsCopyWithImpl<UserStats>(this as UserStats, _$identity);

  /// Serializes this UserStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserStats&&(identical(other.gamesPlayed, gamesPlayed) || other.gamesPlayed == gamesPlayed)&&(identical(other.totalScore, totalScore) || other.totalScore == totalScore)&&(identical(other.correctAnswers, correctAnswers) || other.correctAnswers == correctAnswers)&&(identical(other.wrongAnswers, wrongAnswers) || other.wrongAnswers == wrongAnswers)&&(identical(other.accuracy, accuracy) || other.accuracy == accuracy)&&(identical(other.bestStreak, bestStreak) || other.bestStreak == bestStreak)&&(identical(other.dayStreak, dayStreak) || other.dayStreak == dayStreak)&&(identical(other.globalRank, globalRank) || other.globalRank == globalRank)&&(identical(other.weeklyPoints, weeklyPoints) || other.weeklyPoints == weeklyPoints)&&(identical(other.tier, tier) || other.tier == tier)&&const DeepCollectionEquality().equals(other.modes, modes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,gamesPlayed,totalScore,correctAnswers,wrongAnswers,accuracy,bestStreak,dayStreak,globalRank,weeklyPoints,tier,const DeepCollectionEquality().hash(modes));

@override
String toString() {
  return 'UserStats(gamesPlayed: $gamesPlayed, totalScore: $totalScore, correctAnswers: $correctAnswers, wrongAnswers: $wrongAnswers, accuracy: $accuracy, bestStreak: $bestStreak, dayStreak: $dayStreak, globalRank: $globalRank, weeklyPoints: $weeklyPoints, tier: $tier, modes: $modes)';
}


}

/// @nodoc
abstract mixin class $UserStatsCopyWith<$Res>  {
  factory $UserStatsCopyWith(UserStats value, $Res Function(UserStats) _then) = _$UserStatsCopyWithImpl;
@useResult
$Res call({
 int gamesPlayed, int totalScore, int correctAnswers, int wrongAnswers, double accuracy, int bestStreak, int dayStreak, int? globalRank, int weeklyPoints, TierInfo tier, List<ModeStats> modes
});


$TierInfoCopyWith<$Res> get tier;

}
/// @nodoc
class _$UserStatsCopyWithImpl<$Res>
    implements $UserStatsCopyWith<$Res> {
  _$UserStatsCopyWithImpl(this._self, this._then);

  final UserStats _self;
  final $Res Function(UserStats) _then;

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? gamesPlayed = null,Object? totalScore = null,Object? correctAnswers = null,Object? wrongAnswers = null,Object? accuracy = null,Object? bestStreak = null,Object? dayStreak = null,Object? globalRank = freezed,Object? weeklyPoints = null,Object? tier = null,Object? modes = null,}) {
  return _then(UserStats(
gamesPlayed: null == gamesPlayed ? _self.gamesPlayed : gamesPlayed // ignore: cast_nullable_to_non_nullable
as int,totalScore: null == totalScore ? _self.totalScore : totalScore // ignore: cast_nullable_to_non_nullable
as int,correctAnswers: null == correctAnswers ? _self.correctAnswers : correctAnswers // ignore: cast_nullable_to_non_nullable
as int,wrongAnswers: null == wrongAnswers ? _self.wrongAnswers : wrongAnswers // ignore: cast_nullable_to_non_nullable
as int,accuracy: null == accuracy ? _self.accuracy : accuracy // ignore: cast_nullable_to_non_nullable
as double,bestStreak: null == bestStreak ? _self.bestStreak : bestStreak // ignore: cast_nullable_to_non_nullable
as int,dayStreak: null == dayStreak ? _self.dayStreak : dayStreak // ignore: cast_nullable_to_non_nullable
as int,globalRank: freezed == globalRank ? _self.globalRank : globalRank // ignore: cast_nullable_to_non_nullable
as int?,weeklyPoints: null == weeklyPoints ? _self.weeklyPoints : weeklyPoints // ignore: cast_nullable_to_non_nullable
as int,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as TierInfo,modes: null == modes ? _self.modes : modes // ignore: cast_nullable_to_non_nullable
as List<ModeStats>,
  ));
}
/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TierInfoCopyWith<$Res> get tier {
  
  return $TierInfoCopyWith<$Res>(_self.tier, (value) {
    return _then(_self.copyWith(tier: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserStats].
extension UserStatsPatterns on UserStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserStats value)  $default,){
final _that = this;
switch (_that) {
case _UserStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserStats value)?  $default,){
final _that = this;
switch (_that) {
case _UserStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int gamesPlayed,  int totalScore,  int correctAnswers,  int wrongAnswers,  double accuracy,  int bestStreak,  int dayStreak,  int? globalRank,  int weeklyPoints,  TierInfo tier,  List<ModeStats> modes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserStats() when $default != null:
return $default(_that.gamesPlayed,_that.totalScore,_that.correctAnswers,_that.wrongAnswers,_that.accuracy,_that.bestStreak,_that.dayStreak,_that.globalRank,_that.weeklyPoints,_that.tier,_that.modes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int gamesPlayed,  int totalScore,  int correctAnswers,  int wrongAnswers,  double accuracy,  int bestStreak,  int dayStreak,  int? globalRank,  int weeklyPoints,  TierInfo tier,  List<ModeStats> modes)  $default,) {final _that = this;
switch (_that) {
case _UserStats():
return $default(_that.gamesPlayed,_that.totalScore,_that.correctAnswers,_that.wrongAnswers,_that.accuracy,_that.bestStreak,_that.dayStreak,_that.globalRank,_that.weeklyPoints,_that.tier,_that.modes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int gamesPlayed,  int totalScore,  int correctAnswers,  int wrongAnswers,  double accuracy,  int bestStreak,  int dayStreak,  int? globalRank,  int weeklyPoints,  TierInfo tier,  List<ModeStats> modes)?  $default,) {final _that = this;
switch (_that) {
case _UserStats() when $default != null:
return $default(_that.gamesPlayed,_that.totalScore,_that.correctAnswers,_that.wrongAnswers,_that.accuracy,_that.bestStreak,_that.dayStreak,_that.globalRank,_that.weeklyPoints,_that.tier,_that.modes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserStats implements UserStats {
  const _UserStats({required this.gamesPlayed, required this.totalScore, required this.correctAnswers, required this.wrongAnswers, required this.accuracy, required this.bestStreak, required this.dayStreak, this.globalRank, required this.weeklyPoints, required this.tier, required  List<ModeStats> modes}): _modes = modes;
  factory _UserStats.fromJson(Map<String, dynamic> json) => _$UserStatsFromJson(json);

@override final  int gamesPlayed;
@override final  int totalScore;
@override final  int correctAnswers;
@override final  int wrongAnswers;
@override final  double accuracy;
@override final  int bestStreak;
@override final  int dayStreak;
/// All-time rank across every mode; null until the first completed quiz.
@override final  int? globalRank;
@override final  int weeklyPoints;
@override final  TierInfo tier;
/// Only modes with at least one completed quiz, most-played first.
 final  List<ModeStats> _modes;
/// Only modes with at least one completed quiz, most-played first.
@override List<ModeStats> get modes {
  if (_modes is EqualUnmodifiableListView) return _modes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_modes);
}


/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserStatsCopyWith<_UserStats> get copyWith => __$UserStatsCopyWithImpl<_UserStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserStatsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserStats&&(identical(other.gamesPlayed, gamesPlayed) || other.gamesPlayed == gamesPlayed)&&(identical(other.totalScore, totalScore) || other.totalScore == totalScore)&&(identical(other.correctAnswers, correctAnswers) || other.correctAnswers == correctAnswers)&&(identical(other.wrongAnswers, wrongAnswers) || other.wrongAnswers == wrongAnswers)&&(identical(other.accuracy, accuracy) || other.accuracy == accuracy)&&(identical(other.bestStreak, bestStreak) || other.bestStreak == bestStreak)&&(identical(other.dayStreak, dayStreak) || other.dayStreak == dayStreak)&&(identical(other.globalRank, globalRank) || other.globalRank == globalRank)&&(identical(other.weeklyPoints, weeklyPoints) || other.weeklyPoints == weeklyPoints)&&(identical(other.tier, tier) || other.tier == tier)&&const DeepCollectionEquality().equals(other._modes, _modes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,gamesPlayed,totalScore,correctAnswers,wrongAnswers,accuracy,bestStreak,dayStreak,globalRank,weeklyPoints,tier,const DeepCollectionEquality().hash(_modes));

@override
String toString() {
  return 'UserStats(gamesPlayed: $gamesPlayed, totalScore: $totalScore, correctAnswers: $correctAnswers, wrongAnswers: $wrongAnswers, accuracy: $accuracy, bestStreak: $bestStreak, dayStreak: $dayStreak, globalRank: $globalRank, weeklyPoints: $weeklyPoints, tier: $tier, modes: $modes)';
}


}

/// @nodoc
abstract mixin class _$UserStatsCopyWith<$Res> implements $UserStatsCopyWith<$Res> {
  factory _$UserStatsCopyWith(_UserStats value, $Res Function(_UserStats) _then) = __$UserStatsCopyWithImpl;
@override @useResult
$Res call({
 int gamesPlayed, int totalScore, int correctAnswers, int wrongAnswers, double accuracy, int bestStreak, int dayStreak, int? globalRank, int weeklyPoints, TierInfo tier, List<ModeStats> modes
});


@override $TierInfoCopyWith<$Res> get tier;

}
/// @nodoc
class __$UserStatsCopyWithImpl<$Res>
    implements _$UserStatsCopyWith<$Res> {
  __$UserStatsCopyWithImpl(this._self, this._then);

  final _UserStats _self;
  final $Res Function(_UserStats) _then;

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? gamesPlayed = null,Object? totalScore = null,Object? correctAnswers = null,Object? wrongAnswers = null,Object? accuracy = null,Object? bestStreak = null,Object? dayStreak = null,Object? globalRank = freezed,Object? weeklyPoints = null,Object? tier = null,Object? modes = null,}) {
  return _then(_UserStats(
gamesPlayed: null == gamesPlayed ? _self.gamesPlayed : gamesPlayed // ignore: cast_nullable_to_non_nullable
as int,totalScore: null == totalScore ? _self.totalScore : totalScore // ignore: cast_nullable_to_non_nullable
as int,correctAnswers: null == correctAnswers ? _self.correctAnswers : correctAnswers // ignore: cast_nullable_to_non_nullable
as int,wrongAnswers: null == wrongAnswers ? _self.wrongAnswers : wrongAnswers // ignore: cast_nullable_to_non_nullable
as int,accuracy: null == accuracy ? _self.accuracy : accuracy // ignore: cast_nullable_to_non_nullable
as double,bestStreak: null == bestStreak ? _self.bestStreak : bestStreak // ignore: cast_nullable_to_non_nullable
as int,dayStreak: null == dayStreak ? _self.dayStreak : dayStreak // ignore: cast_nullable_to_non_nullable
as int,globalRank: freezed == globalRank ? _self.globalRank : globalRank // ignore: cast_nullable_to_non_nullable
as int?,weeklyPoints: null == weeklyPoints ? _self.weeklyPoints : weeklyPoints // ignore: cast_nullable_to_non_nullable
as int,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as TierInfo,modes: null == modes ? _self._modes : modes // ignore: cast_nullable_to_non_nullable
as List<ModeStats>,
  ));
}

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$TierInfoCopyWith<$Res> get tier {
  
  return $TierInfoCopyWith<$Res>(_self.tier, (value) {
    return _then(_self.copyWith(tier: value));
  });
}
}


/// @nodoc
mixin _$ModeStats {

 GameMode get gameMode; int get gamesPlayed; int get totalScore; int get bestScore; double get accuracy;
/// Create a copy of ModeStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ModeStatsCopyWith<ModeStats> get copyWith => _$ModeStatsCopyWithImpl<ModeStats>(this as ModeStats, _$identity);

  /// Serializes this ModeStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ModeStats&&(identical(other.gameMode, gameMode) || other.gameMode == gameMode)&&(identical(other.gamesPlayed, gamesPlayed) || other.gamesPlayed == gamesPlayed)&&(identical(other.totalScore, totalScore) || other.totalScore == totalScore)&&(identical(other.bestScore, bestScore) || other.bestScore == bestScore)&&(identical(other.accuracy, accuracy) || other.accuracy == accuracy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,gameMode,gamesPlayed,totalScore,bestScore,accuracy);

@override
String toString() {
  return 'ModeStats(gameMode: $gameMode, gamesPlayed: $gamesPlayed, totalScore: $totalScore, bestScore: $bestScore, accuracy: $accuracy)';
}


}

/// @nodoc
abstract mixin class $ModeStatsCopyWith<$Res>  {
  factory $ModeStatsCopyWith(ModeStats value, $Res Function(ModeStats) _then) = _$ModeStatsCopyWithImpl;
@useResult
$Res call({
 GameMode gameMode, int gamesPlayed, int totalScore, int bestScore, double accuracy
});




}
/// @nodoc
class _$ModeStatsCopyWithImpl<$Res>
    implements $ModeStatsCopyWith<$Res> {
  _$ModeStatsCopyWithImpl(this._self, this._then);

  final ModeStats _self;
  final $Res Function(ModeStats) _then;

/// Create a copy of ModeStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? gameMode = null,Object? gamesPlayed = null,Object? totalScore = null,Object? bestScore = null,Object? accuracy = null,}) {
  return _then(ModeStats(
gameMode: null == gameMode ? _self.gameMode : gameMode // ignore: cast_nullable_to_non_nullable
as GameMode,gamesPlayed: null == gamesPlayed ? _self.gamesPlayed : gamesPlayed // ignore: cast_nullable_to_non_nullable
as int,totalScore: null == totalScore ? _self.totalScore : totalScore // ignore: cast_nullable_to_non_nullable
as int,bestScore: null == bestScore ? _self.bestScore : bestScore // ignore: cast_nullable_to_non_nullable
as int,accuracy: null == accuracy ? _self.accuracy : accuracy // ignore: cast_nullable_to_non_nullable
as double,
  ));
}

}


/// Adds pattern-matching-related methods to [ModeStats].
extension ModeStatsPatterns on ModeStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ModeStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ModeStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ModeStats value)  $default,){
final _that = this;
switch (_that) {
case _ModeStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ModeStats value)?  $default,){
final _that = this;
switch (_that) {
case _ModeStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( GameMode gameMode,  int gamesPlayed,  int totalScore,  int bestScore,  double accuracy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ModeStats() when $default != null:
return $default(_that.gameMode,_that.gamesPlayed,_that.totalScore,_that.bestScore,_that.accuracy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( GameMode gameMode,  int gamesPlayed,  int totalScore,  int bestScore,  double accuracy)  $default,) {final _that = this;
switch (_that) {
case _ModeStats():
return $default(_that.gameMode,_that.gamesPlayed,_that.totalScore,_that.bestScore,_that.accuracy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( GameMode gameMode,  int gamesPlayed,  int totalScore,  int bestScore,  double accuracy)?  $default,) {final _that = this;
switch (_that) {
case _ModeStats() when $default != null:
return $default(_that.gameMode,_that.gamesPlayed,_that.totalScore,_that.bestScore,_that.accuracy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ModeStats implements ModeStats {
  const _ModeStats({required this.gameMode, required this.gamesPlayed, required this.totalScore, required this.bestScore, required this.accuracy});
  factory _ModeStats.fromJson(Map<String, dynamic> json) => _$ModeStatsFromJson(json);

@override final  GameMode gameMode;
@override final  int gamesPlayed;
@override final  int totalScore;
@override final  int bestScore;
@override final  double accuracy;

/// Create a copy of ModeStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModeStatsCopyWith<_ModeStats> get copyWith => __$ModeStatsCopyWithImpl<_ModeStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ModeStatsToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModeStats&&(identical(other.gameMode, gameMode) || other.gameMode == gameMode)&&(identical(other.gamesPlayed, gamesPlayed) || other.gamesPlayed == gamesPlayed)&&(identical(other.totalScore, totalScore) || other.totalScore == totalScore)&&(identical(other.bestScore, bestScore) || other.bestScore == bestScore)&&(identical(other.accuracy, accuracy) || other.accuracy == accuracy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,gameMode,gamesPlayed,totalScore,bestScore,accuracy);

@override
String toString() {
  return 'ModeStats(gameMode: $gameMode, gamesPlayed: $gamesPlayed, totalScore: $totalScore, bestScore: $bestScore, accuracy: $accuracy)';
}


}

/// @nodoc
abstract mixin class _$ModeStatsCopyWith<$Res> implements $ModeStatsCopyWith<$Res> {
  factory _$ModeStatsCopyWith(_ModeStats value, $Res Function(_ModeStats) _then) = __$ModeStatsCopyWithImpl;
@override @useResult
$Res call({
 GameMode gameMode, int gamesPlayed, int totalScore, int bestScore, double accuracy
});




}
/// @nodoc
class __$ModeStatsCopyWithImpl<$Res>
    implements _$ModeStatsCopyWith<$Res> {
  __$ModeStatsCopyWithImpl(this._self, this._then);

  final _ModeStats _self;
  final $Res Function(_ModeStats) _then;

/// Create a copy of ModeStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? gameMode = null,Object? gamesPlayed = null,Object? totalScore = null,Object? bestScore = null,Object? accuracy = null,}) {
  return _then(_ModeStats(
gameMode: null == gameMode ? _self.gameMode : gameMode // ignore: cast_nullable_to_non_nullable
as GameMode,gamesPlayed: null == gamesPlayed ? _self.gamesPlayed : gamesPlayed // ignore: cast_nullable_to_non_nullable
as int,totalScore: null == totalScore ? _self.totalScore : totalScore // ignore: cast_nullable_to_non_nullable
as int,bestScore: null == bestScore ? _self.bestScore : bestScore // ignore: cast_nullable_to_non_nullable
as int,accuracy: null == accuracy ? _self.accuracy : accuracy // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}


/// @nodoc
mixin _$QuizHistoryItem {

 String get sessionId; String? get quizName; QuizSourceType get sourceType; GameMode get gameMode; QuizDifficulty get difficulty; int get score; int get correctAnswers; int get wrongAnswers; int get bestStreak; DateTime get completedAt;
/// Create a copy of QuizHistoryItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuizHistoryItemCopyWith<QuizHistoryItem> get copyWith => _$QuizHistoryItemCopyWithImpl<QuizHistoryItem>(this as QuizHistoryItem, _$identity);

  /// Serializes this QuizHistoryItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuizHistoryItem&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.quizName, quizName) || other.quizName == quizName)&&(identical(other.sourceType, sourceType) || other.sourceType == sourceType)&&(identical(other.gameMode, gameMode) || other.gameMode == gameMode)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.score, score) || other.score == score)&&(identical(other.correctAnswers, correctAnswers) || other.correctAnswers == correctAnswers)&&(identical(other.wrongAnswers, wrongAnswers) || other.wrongAnswers == wrongAnswers)&&(identical(other.bestStreak, bestStreak) || other.bestStreak == bestStreak)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionId,quizName,sourceType,gameMode,difficulty,score,correctAnswers,wrongAnswers,bestStreak,completedAt);

@override
String toString() {
  return 'QuizHistoryItem(sessionId: $sessionId, quizName: $quizName, sourceType: $sourceType, gameMode: $gameMode, difficulty: $difficulty, score: $score, correctAnswers: $correctAnswers, wrongAnswers: $wrongAnswers, bestStreak: $bestStreak, completedAt: $completedAt)';
}


}

/// @nodoc
abstract mixin class $QuizHistoryItemCopyWith<$Res>  {
  factory $QuizHistoryItemCopyWith(QuizHistoryItem value, $Res Function(QuizHistoryItem) _then) = _$QuizHistoryItemCopyWithImpl;
@useResult
$Res call({
 String sessionId, String? quizName, QuizSourceType sourceType, GameMode gameMode, QuizDifficulty difficulty, int score, int correctAnswers, int wrongAnswers, int bestStreak, DateTime completedAt
});




}
/// @nodoc
class _$QuizHistoryItemCopyWithImpl<$Res>
    implements $QuizHistoryItemCopyWith<$Res> {
  _$QuizHistoryItemCopyWithImpl(this._self, this._then);

  final QuizHistoryItem _self;
  final $Res Function(QuizHistoryItem) _then;

/// Create a copy of QuizHistoryItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? quizName = freezed,Object? sourceType = null,Object? gameMode = null,Object? difficulty = null,Object? score = null,Object? correctAnswers = null,Object? wrongAnswers = null,Object? bestStreak = null,Object? completedAt = null,}) {
  return _then(QuizHistoryItem(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,quizName: freezed == quizName ? _self.quizName : quizName // ignore: cast_nullable_to_non_nullable
as String?,sourceType: null == sourceType ? _self.sourceType : sourceType // ignore: cast_nullable_to_non_nullable
as QuizSourceType,gameMode: null == gameMode ? _self.gameMode : gameMode // ignore: cast_nullable_to_non_nullable
as GameMode,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,correctAnswers: null == correctAnswers ? _self.correctAnswers : correctAnswers // ignore: cast_nullable_to_non_nullable
as int,wrongAnswers: null == wrongAnswers ? _self.wrongAnswers : wrongAnswers // ignore: cast_nullable_to_non_nullable
as int,bestStreak: null == bestStreak ? _self.bestStreak : bestStreak // ignore: cast_nullable_to_non_nullable
as int,completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [QuizHistoryItem].
extension QuizHistoryItemPatterns on QuizHistoryItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuizHistoryItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuizHistoryItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuizHistoryItem value)  $default,){
final _that = this;
switch (_that) {
case _QuizHistoryItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuizHistoryItem value)?  $default,){
final _that = this;
switch (_that) {
case _QuizHistoryItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String sessionId,  String? quizName,  QuizSourceType sourceType,  GameMode gameMode,  QuizDifficulty difficulty,  int score,  int correctAnswers,  int wrongAnswers,  int bestStreak,  DateTime completedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuizHistoryItem() when $default != null:
return $default(_that.sessionId,_that.quizName,_that.sourceType,_that.gameMode,_that.difficulty,_that.score,_that.correctAnswers,_that.wrongAnswers,_that.bestStreak,_that.completedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String sessionId,  String? quizName,  QuizSourceType sourceType,  GameMode gameMode,  QuizDifficulty difficulty,  int score,  int correctAnswers,  int wrongAnswers,  int bestStreak,  DateTime completedAt)  $default,) {final _that = this;
switch (_that) {
case _QuizHistoryItem():
return $default(_that.sessionId,_that.quizName,_that.sourceType,_that.gameMode,_that.difficulty,_that.score,_that.correctAnswers,_that.wrongAnswers,_that.bestStreak,_that.completedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String sessionId,  String? quizName,  QuizSourceType sourceType,  GameMode gameMode,  QuizDifficulty difficulty,  int score,  int correctAnswers,  int wrongAnswers,  int bestStreak,  DateTime completedAt)?  $default,) {final _that = this;
switch (_that) {
case _QuizHistoryItem() when $default != null:
return $default(_that.sessionId,_that.quizName,_that.sourceType,_that.gameMode,_that.difficulty,_that.score,_that.correctAnswers,_that.wrongAnswers,_that.bestStreak,_that.completedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuizHistoryItem implements QuizHistoryItem {
  const _QuizHistoryItem({required this.sessionId, this.quizName, required this.sourceType, this.gameMode = GameMode.classic, required this.difficulty, required this.score, required this.correctAnswers, required this.wrongAnswers, required this.bestStreak, required this.completedAt});
  factory _QuizHistoryItem.fromJson(Map<String, dynamic> json) => _$QuizHistoryItemFromJson(json);

@override final  String sessionId;
@override final  String? quizName;
@override final  QuizSourceType sourceType;
@override@JsonKey() final  GameMode gameMode;
@override final  QuizDifficulty difficulty;
@override final  int score;
@override final  int correctAnswers;
@override final  int wrongAnswers;
@override final  int bestStreak;
@override final  DateTime completedAt;

/// Create a copy of QuizHistoryItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuizHistoryItemCopyWith<_QuizHistoryItem> get copyWith => __$QuizHistoryItemCopyWithImpl<_QuizHistoryItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuizHistoryItemToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuizHistoryItem&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.quizName, quizName) || other.quizName == quizName)&&(identical(other.sourceType, sourceType) || other.sourceType == sourceType)&&(identical(other.gameMode, gameMode) || other.gameMode == gameMode)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.score, score) || other.score == score)&&(identical(other.correctAnswers, correctAnswers) || other.correctAnswers == correctAnswers)&&(identical(other.wrongAnswers, wrongAnswers) || other.wrongAnswers == wrongAnswers)&&(identical(other.bestStreak, bestStreak) || other.bestStreak == bestStreak)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,sessionId,quizName,sourceType,gameMode,difficulty,score,correctAnswers,wrongAnswers,bestStreak,completedAt);

@override
String toString() {
  return 'QuizHistoryItem(sessionId: $sessionId, quizName: $quizName, sourceType: $sourceType, gameMode: $gameMode, difficulty: $difficulty, score: $score, correctAnswers: $correctAnswers, wrongAnswers: $wrongAnswers, bestStreak: $bestStreak, completedAt: $completedAt)';
}


}

/// @nodoc
abstract mixin class _$QuizHistoryItemCopyWith<$Res> implements $QuizHistoryItemCopyWith<$Res> {
  factory _$QuizHistoryItemCopyWith(_QuizHistoryItem value, $Res Function(_QuizHistoryItem) _then) = __$QuizHistoryItemCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String? quizName, QuizSourceType sourceType, GameMode gameMode, QuizDifficulty difficulty, int score, int correctAnswers, int wrongAnswers, int bestStreak, DateTime completedAt
});




}
/// @nodoc
class __$QuizHistoryItemCopyWithImpl<$Res>
    implements _$QuizHistoryItemCopyWith<$Res> {
  __$QuizHistoryItemCopyWithImpl(this._self, this._then);

  final _QuizHistoryItem _self;
  final $Res Function(_QuizHistoryItem) _then;

/// Create a copy of QuizHistoryItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? quizName = freezed,Object? sourceType = null,Object? gameMode = null,Object? difficulty = null,Object? score = null,Object? correctAnswers = null,Object? wrongAnswers = null,Object? bestStreak = null,Object? completedAt = null,}) {
  return _then(_QuizHistoryItem(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,quizName: freezed == quizName ? _self.quizName : quizName // ignore: cast_nullable_to_non_nullable
as String?,sourceType: null == sourceType ? _self.sourceType : sourceType // ignore: cast_nullable_to_non_nullable
as QuizSourceType,gameMode: null == gameMode ? _self.gameMode : gameMode // ignore: cast_nullable_to_non_nullable
as GameMode,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,correctAnswers: null == correctAnswers ? _self.correctAnswers : correctAnswers // ignore: cast_nullable_to_non_nullable
as int,wrongAnswers: null == wrongAnswers ? _self.wrongAnswers : wrongAnswers // ignore: cast_nullable_to_non_nullable
as int,bestStreak: null == bestStreak ? _self.bestStreak : bestStreak // ignore: cast_nullable_to_non_nullable
as int,completedAt: null == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
