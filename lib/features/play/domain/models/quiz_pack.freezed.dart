// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'quiz_pack.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuizPack {

 String get id; String get title; QuizDifficulty get difficulty; int get questionCount;/// Key the card maps to an icon (see PlayTab); unknown keys fall back
/// to a generic music icon.
 String get icon;/// `"#RRGGBB"`.
 String get accentColor; int get timesPlayed; int? get bestScore;
/// Create a copy of QuizPack
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuizPackCopyWith<QuizPack> get copyWith => _$QuizPackCopyWithImpl<QuizPack>(this as QuizPack, _$identity);

  /// Serializes this QuizPack to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuizPack&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.questionCount, questionCount) || other.questionCount == questionCount)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.accentColor, accentColor) || other.accentColor == accentColor)&&(identical(other.timesPlayed, timesPlayed) || other.timesPlayed == timesPlayed)&&(identical(other.bestScore, bestScore) || other.bestScore == bestScore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,difficulty,questionCount,icon,accentColor,timesPlayed,bestScore);

@override
String toString() {
  return 'QuizPack(id: $id, title: $title, difficulty: $difficulty, questionCount: $questionCount, icon: $icon, accentColor: $accentColor, timesPlayed: $timesPlayed, bestScore: $bestScore)';
}


}

/// @nodoc
abstract mixin class $QuizPackCopyWith<$Res>  {
  factory $QuizPackCopyWith(QuizPack value, $Res Function(QuizPack) _then) = _$QuizPackCopyWithImpl;
@useResult
$Res call({
 String id, String title, QuizDifficulty difficulty, int questionCount, String icon, String accentColor, int timesPlayed, int? bestScore
});




}
/// @nodoc
class _$QuizPackCopyWithImpl<$Res>
    implements $QuizPackCopyWith<$Res> {
  _$QuizPackCopyWithImpl(this._self, this._then);

  final QuizPack _self;
  final $Res Function(QuizPack) _then;

/// Create a copy of QuizPack
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? difficulty = null,Object? questionCount = null,Object? icon = null,Object? accentColor = null,Object? timesPlayed = null,Object? bestScore = freezed,}) {
  return _then(QuizPack(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String,accentColor: null == accentColor ? _self.accentColor : accentColor // ignore: cast_nullable_to_non_nullable
as String,timesPlayed: null == timesPlayed ? _self.timesPlayed : timesPlayed // ignore: cast_nullable_to_non_nullable
as int,bestScore: freezed == bestScore ? _self.bestScore : bestScore // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [QuizPack].
extension QuizPackPatterns on QuizPack {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuizPack value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuizPack() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuizPack value)  $default,){
final _that = this;
switch (_that) {
case _QuizPack():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuizPack value)?  $default,){
final _that = this;
switch (_that) {
case _QuizPack() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  QuizDifficulty difficulty,  int questionCount,  String icon,  String accentColor,  int timesPlayed,  int? bestScore)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuizPack() when $default != null:
return $default(_that.id,_that.title,_that.difficulty,_that.questionCount,_that.icon,_that.accentColor,_that.timesPlayed,_that.bestScore);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  QuizDifficulty difficulty,  int questionCount,  String icon,  String accentColor,  int timesPlayed,  int? bestScore)  $default,) {final _that = this;
switch (_that) {
case _QuizPack():
return $default(_that.id,_that.title,_that.difficulty,_that.questionCount,_that.icon,_that.accentColor,_that.timesPlayed,_that.bestScore);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  QuizDifficulty difficulty,  int questionCount,  String icon,  String accentColor,  int timesPlayed,  int? bestScore)?  $default,) {final _that = this;
switch (_that) {
case _QuizPack() when $default != null:
return $default(_that.id,_that.title,_that.difficulty,_that.questionCount,_that.icon,_that.accentColor,_that.timesPlayed,_that.bestScore);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuizPack implements QuizPack {
  const _QuizPack({required this.id, required this.title, required this.difficulty, required this.questionCount, required this.icon, required this.accentColor, required this.timesPlayed, this.bestScore});
  factory _QuizPack.fromJson(Map<String, dynamic> json) => _$QuizPackFromJson(json);

@override final  String id;
@override final  String title;
@override final  QuizDifficulty difficulty;
@override final  int questionCount;
/// Key the card maps to an icon (see PlayTab); unknown keys fall back
/// to a generic music icon.
@override final  String icon;
/// `"#RRGGBB"`.
@override final  String accentColor;
@override final  int timesPlayed;
@override final  int? bestScore;

/// Create a copy of QuizPack
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuizPackCopyWith<_QuizPack> get copyWith => __$QuizPackCopyWithImpl<_QuizPack>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuizPackToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuizPack&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&(identical(other.questionCount, questionCount) || other.questionCount == questionCount)&&(identical(other.icon, icon) || other.icon == icon)&&(identical(other.accentColor, accentColor) || other.accentColor == accentColor)&&(identical(other.timesPlayed, timesPlayed) || other.timesPlayed == timesPlayed)&&(identical(other.bestScore, bestScore) || other.bestScore == bestScore));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,difficulty,questionCount,icon,accentColor,timesPlayed,bestScore);

@override
String toString() {
  return 'QuizPack(id: $id, title: $title, difficulty: $difficulty, questionCount: $questionCount, icon: $icon, accentColor: $accentColor, timesPlayed: $timesPlayed, bestScore: $bestScore)';
}


}

/// @nodoc
abstract mixin class _$QuizPackCopyWith<$Res> implements $QuizPackCopyWith<$Res> {
  factory _$QuizPackCopyWith(_QuizPack value, $Res Function(_QuizPack) _then) = __$QuizPackCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, QuizDifficulty difficulty, int questionCount, String icon, String accentColor, int timesPlayed, int? bestScore
});




}
/// @nodoc
class __$QuizPackCopyWithImpl<$Res>
    implements _$QuizPackCopyWith<$Res> {
  __$QuizPackCopyWithImpl(this._self, this._then);

  final _QuizPack _self;
  final $Res Function(_QuizPack) _then;

/// Create a copy of QuizPack
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? difficulty = null,Object? questionCount = null,Object? icon = null,Object? accentColor = null,Object? timesPlayed = null,Object? bestScore = freezed,}) {
  return _then(_QuizPack(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as QuizDifficulty,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,icon: null == icon ? _self.icon : icon // ignore: cast_nullable_to_non_nullable
as String,accentColor: null == accentColor ? _self.accentColor : accentColor // ignore: cast_nullable_to_non_nullable
as String,timesPlayed: null == timesPlayed ? _self.timesPlayed : timesPlayed // ignore: cast_nullable_to_non_nullable
as int,bestScore: freezed == bestScore ? _self.bestScore : bestScore // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}

// dart format on
