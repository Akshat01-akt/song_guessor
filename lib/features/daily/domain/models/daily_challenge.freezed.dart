// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'daily_challenge.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DailyChallenge {

 DateTime get challengeDate; String get quizId; int get questionCount; QuizDifficulty get difficulty;/// Next UTC midnight, when a new challenge replaces this one.
 DateTime get resetsAt; DailyChallengeStatus get status;/// Completed only; includes the streak bonus.
 int? get myScore; int? get myRank; int get totalPlayers;/// Days in a row — through today once completed, otherwise the run that
/// playing today would extend.
 int get dailyStreak;/// Completed: the bonus in [myScore]. Otherwise: what playing now earns.
 int get streakBonus;
/// Create a copy of DailyChallenge
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DailyChallengeCopyWith<DailyChallenge> get copyWith => _$DailyChallengeCopyWithImpl<DailyChallenge>(this as DailyChallenge, _$identity);

  /// Serializes this DailyChallenge to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DailyChallenge&&(identical(other.challengeDate, challengeDate) || other.challengeDate == challengeDate)&&(identical(other.quizId, quizId) || other.quizId == quizId)&&(identical(other.questionCount, questionCount) || other.questionCount == questionCount)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.myScore, myScore) || other.myScore == myScore)&&(identical(other.myRank, myRank) || other.myRank == myRank)&&(identical(other.totalPlayers, totalPlayers) || other.totalPlayers == totalPlayers)&&(identical(other.dailyStreak, dailyStreak) || other.dailyStreak == dailyStreak)&&(identical(other.streakBonus, streakBonus) || other.streakBonus == streakBonus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,challengeDate,quizId,questionCount,difficulty,resetsAt,status,myScore,myRank,totalPlayers,dailyStreak,streakBonus);

@override
String toString() {
  return 'DailyChallenge(challengeDate: $challengeDate, quizId: $quizId, questionCount: $questionCount, difficulty: $difficulty, resetsAt: $resetsAt, status: $status, myScore: $myScore, myRank: $myRank, totalPlayers: $totalPlayers, dailyStreak: $dailyStreak, streakBonus: $streakBonus)';
}


}

/// @nodoc
abstract mixin class $DailyChallengeCopyWith<$Res>  {
  factory $DailyChallengeCopyWith(DailyChallenge value, $Res Function(DailyChallenge) _then) = _$DailyChallengeCopyWithImpl;
@useResult
$Res call({
 DateTime challengeDate, String quizId, int questionCount, QuizDifficulty difficulty, DateTime resetsAt, DailyChallengeStatus status, int? myScore, int? myRank, int totalPlayers, int dailyStreak, int streakBonus
});




}
/// @nodoc
class _$DailyChallengeCopyWithImpl<$Res>
    implements $DailyChallengeCopyWith<$Res> {
  _$DailyChallengeCopyWithImpl(this._self, this._then);

  final DailyChallenge _self;
  final $Res Function(DailyChallenge) _then;

/// Create a copy of DailyChallenge
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? challengeDate = null,Object? quizId = null,Object? questionCount = null,Object? difficulty = null,Object? resetsAt = null,Object? status = null,Object? myScore = freezed,Object? myRank = freezed,Object? totalPlayers = null,Object? dailyStreak = null,Object? streakBonus = null,}) {
  return _then(DailyChallenge(
challengeDate: null == challengeDate ? _self.challengeDate : challengeDate // ignore: cast_nullable_to_non_nullable
as DateTime,quizId: null == quizId ? _self.quizId : quizId // ignore: cast_nullable_to_non_nullable
as String,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,resetsAt: null == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DailyChallengeStatus,myScore: freezed == myScore ? _self.myScore : myScore // ignore: cast_nullable_to_non_nullable
as int?,myRank: freezed == myRank ? _self.myRank : myRank // ignore: cast_nullable_to_non_nullable
as int?,totalPlayers: null == totalPlayers ? _self.totalPlayers : totalPlayers // ignore: cast_nullable_to_non_nullable
as int,dailyStreak: null == dailyStreak ? _self.dailyStreak : dailyStreak // ignore: cast_nullable_to_non_nullable
as int,streakBonus: null == streakBonus ? _self.streakBonus : streakBonus // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DailyChallenge].
extension DailyChallengePatterns on DailyChallenge {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DailyChallenge value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DailyChallenge() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DailyChallenge value)  $default,){
final _that = this;
switch (_that) {
case _DailyChallenge():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DailyChallenge value)?  $default,){
final _that = this;
switch (_that) {
case _DailyChallenge() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime challengeDate,  String quizId,  int questionCount,  QuizDifficulty difficulty,  DateTime resetsAt,  DailyChallengeStatus status,  int? myScore,  int? myRank,  int totalPlayers,  int dailyStreak,  int streakBonus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DailyChallenge() when $default != null:
return $default(_that.challengeDate,_that.quizId,_that.questionCount,_that.difficulty,_that.resetsAt,_that.status,_that.myScore,_that.myRank,_that.totalPlayers,_that.dailyStreak,_that.streakBonus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime challengeDate,  String quizId,  int questionCount,  QuizDifficulty difficulty,  DateTime resetsAt,  DailyChallengeStatus status,  int? myScore,  int? myRank,  int totalPlayers,  int dailyStreak,  int streakBonus)  $default,) {final _that = this;
switch (_that) {
case _DailyChallenge():
return $default(_that.challengeDate,_that.quizId,_that.questionCount,_that.difficulty,_that.resetsAt,_that.status,_that.myScore,_that.myRank,_that.totalPlayers,_that.dailyStreak,_that.streakBonus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime challengeDate,  String quizId,  int questionCount,  QuizDifficulty difficulty,  DateTime resetsAt,  DailyChallengeStatus status,  int? myScore,  int? myRank,  int totalPlayers,  int dailyStreak,  int streakBonus)?  $default,) {final _that = this;
switch (_that) {
case _DailyChallenge() when $default != null:
return $default(_that.challengeDate,_that.quizId,_that.questionCount,_that.difficulty,_that.resetsAt,_that.status,_that.myScore,_that.myRank,_that.totalPlayers,_that.dailyStreak,_that.streakBonus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DailyChallenge implements DailyChallenge {
  const _DailyChallenge({required this.challengeDate, required this.quizId, required this.questionCount, required this.difficulty, required this.resetsAt, required this.status, this.myScore, this.myRank, required this.totalPlayers, required this.dailyStreak, required this.streakBonus});
  factory _DailyChallenge.fromJson(Map<String, dynamic> json) => _$DailyChallengeFromJson(json);

@override final  DateTime challengeDate;
@override final  String quizId;
@override final  int questionCount;
@override final  QuizDifficulty difficulty;
/// Next UTC midnight, when a new challenge replaces this one.
@override final  DateTime resetsAt;
@override final  DailyChallengeStatus status;
/// Completed only; includes the streak bonus.
@override final  int? myScore;
@override final  int? myRank;
@override final  int totalPlayers;
/// Days in a row — through today once completed, otherwise the run that
/// playing today would extend.
@override final  int dailyStreak;
/// Completed: the bonus in [myScore]. Otherwise: what playing now earns.
@override final  int streakBonus;

/// Create a copy of DailyChallenge
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DailyChallengeCopyWith<_DailyChallenge> get copyWith => __$DailyChallengeCopyWithImpl<_DailyChallenge>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DailyChallengeToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DailyChallenge&&(identical(other.challengeDate, challengeDate) || other.challengeDate == challengeDate)&&(identical(other.quizId, quizId) || other.quizId == quizId)&&(identical(other.questionCount, questionCount) || other.questionCount == questionCount)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.resetsAt, resetsAt) || other.resetsAt == resetsAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.myScore, myScore) || other.myScore == myScore)&&(identical(other.myRank, myRank) || other.myRank == myRank)&&(identical(other.totalPlayers, totalPlayers) || other.totalPlayers == totalPlayers)&&(identical(other.dailyStreak, dailyStreak) || other.dailyStreak == dailyStreak)&&(identical(other.streakBonus, streakBonus) || other.streakBonus == streakBonus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,challengeDate,quizId,questionCount,difficulty,resetsAt,status,myScore,myRank,totalPlayers,dailyStreak,streakBonus);

@override
String toString() {
  return 'DailyChallenge(challengeDate: $challengeDate, quizId: $quizId, questionCount: $questionCount, difficulty: $difficulty, resetsAt: $resetsAt, status: $status, myScore: $myScore, myRank: $myRank, totalPlayers: $totalPlayers, dailyStreak: $dailyStreak, streakBonus: $streakBonus)';
}


}

/// @nodoc
abstract mixin class _$DailyChallengeCopyWith<$Res> implements $DailyChallengeCopyWith<$Res> {
  factory _$DailyChallengeCopyWith(_DailyChallenge value, $Res Function(_DailyChallenge) _then) = __$DailyChallengeCopyWithImpl;
@override @useResult
$Res call({
 DateTime challengeDate, String quizId, int questionCount, QuizDifficulty difficulty, DateTime resetsAt, DailyChallengeStatus status, int? myScore, int? myRank, int totalPlayers, int dailyStreak, int streakBonus
});




}
/// @nodoc
class __$DailyChallengeCopyWithImpl<$Res>
    implements _$DailyChallengeCopyWith<$Res> {
  __$DailyChallengeCopyWithImpl(this._self, this._then);

  final _DailyChallenge _self;
  final $Res Function(_DailyChallenge) _then;

/// Create a copy of DailyChallenge
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? challengeDate = null,Object? quizId = null,Object? questionCount = null,Object? difficulty = null,Object? resetsAt = null,Object? status = null,Object? myScore = freezed,Object? myRank = freezed,Object? totalPlayers = null,Object? dailyStreak = null,Object? streakBonus = null,}) {
  return _then(_DailyChallenge(
challengeDate: null == challengeDate ? _self.challengeDate : challengeDate // ignore: cast_nullable_to_non_nullable
as DateTime,quizId: null == quizId ? _self.quizId : quizId // ignore: cast_nullable_to_non_nullable
as String,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,resetsAt: null == resetsAt ? _self.resetsAt : resetsAt // ignore: cast_nullable_to_non_nullable
as DateTime,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DailyChallengeStatus,myScore: freezed == myScore ? _self.myScore : myScore // ignore: cast_nullable_to_non_nullable
as int?,myRank: freezed == myRank ? _self.myRank : myRank // ignore: cast_nullable_to_non_nullable
as int?,totalPlayers: null == totalPlayers ? _self.totalPlayers : totalPlayers // ignore: cast_nullable_to_non_nullable
as int,dailyStreak: null == dailyStreak ? _self.dailyStreak : dailyStreak // ignore: cast_nullable_to_non_nullable
as int,streakBonus: null == streakBonus ? _self.streakBonus : streakBonus // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
