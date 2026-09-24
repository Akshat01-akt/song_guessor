// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'music_catalog_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ArtistSearchResult {

 String get provider; String get providerArtistId; String get name; String? get imageUrl; String? get genre;
/// Create a copy of ArtistSearchResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ArtistSearchResultCopyWith<ArtistSearchResult> get copyWith => _$ArtistSearchResultCopyWithImpl<ArtistSearchResult>(this as ArtistSearchResult, _$identity);

  /// Serializes this ArtistSearchResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ArtistSearchResult&&(identical(other.provider, provider) || other.provider == provider)&&(identical(other.providerArtistId, providerArtistId) || other.providerArtistId == providerArtistId)&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.genre, genre) || other.genre == genre));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,provider,providerArtistId,name,imageUrl,genre);

@override
String toString() {
  return 'ArtistSearchResult(provider: $provider, providerArtistId: $providerArtistId, name: $name, imageUrl: $imageUrl, genre: $genre)';
}


}

/// @nodoc
abstract mixin class $ArtistSearchResultCopyWith<$Res>  {
  factory $ArtistSearchResultCopyWith(ArtistSearchResult value, $Res Function(ArtistSearchResult) _then) = _$ArtistSearchResultCopyWithImpl;
@useResult
$Res call({
 String provider, String providerArtistId, String name, String? imageUrl, String? genre
});




}
/// @nodoc
class _$ArtistSearchResultCopyWithImpl<$Res>
    implements $ArtistSearchResultCopyWith<$Res> {
  _$ArtistSearchResultCopyWithImpl(this._self, this._then);

  final ArtistSearchResult _self;
  final $Res Function(ArtistSearchResult) _then;

/// Create a copy of ArtistSearchResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? provider = null,Object? providerArtistId = null,Object? name = null,Object? imageUrl = freezed,Object? genre = freezed,}) {
  return _then(ArtistSearchResult(
provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String,providerArtistId: null == providerArtistId ? _self.providerArtistId : providerArtistId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,genre: freezed == genre ? _self.genre : genre // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ArtistSearchResult].
extension ArtistSearchResultPatterns on ArtistSearchResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ArtistSearchResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ArtistSearchResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ArtistSearchResult value)  $default,){
final _that = this;
switch (_that) {
case _ArtistSearchResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ArtistSearchResult value)?  $default,){
final _that = this;
switch (_that) {
case _ArtistSearchResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String provider,  String providerArtistId,  String name,  String? imageUrl,  String? genre)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ArtistSearchResult() when $default != null:
return $default(_that.provider,_that.providerArtistId,_that.name,_that.imageUrl,_that.genre);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String provider,  String providerArtistId,  String name,  String? imageUrl,  String? genre)  $default,) {final _that = this;
switch (_that) {
case _ArtistSearchResult():
return $default(_that.provider,_that.providerArtistId,_that.name,_that.imageUrl,_that.genre);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String provider,  String providerArtistId,  String name,  String? imageUrl,  String? genre)?  $default,) {final _that = this;
switch (_that) {
case _ArtistSearchResult() when $default != null:
return $default(_that.provider,_that.providerArtistId,_that.name,_that.imageUrl,_that.genre);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ArtistSearchResult implements ArtistSearchResult {
  const _ArtistSearchResult({required this.provider, required this.providerArtistId, required this.name, this.imageUrl, this.genre});
  factory _ArtistSearchResult.fromJson(Map<String, dynamic> json) => _$ArtistSearchResultFromJson(json);

@override final  String provider;
@override final  String providerArtistId;
@override final  String name;
@override final  String? imageUrl;
@override final  String? genre;

/// Create a copy of ArtistSearchResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ArtistSearchResultCopyWith<_ArtistSearchResult> get copyWith => __$ArtistSearchResultCopyWithImpl<_ArtistSearchResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ArtistSearchResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ArtistSearchResult&&(identical(other.provider, provider) || other.provider == provider)&&(identical(other.providerArtistId, providerArtistId) || other.providerArtistId == providerArtistId)&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&(identical(other.genre, genre) || other.genre == genre));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,provider,providerArtistId,name,imageUrl,genre);

@override
String toString() {
  return 'ArtistSearchResult(provider: $provider, providerArtistId: $providerArtistId, name: $name, imageUrl: $imageUrl, genre: $genre)';
}


}

/// @nodoc
abstract mixin class _$ArtistSearchResultCopyWith<$Res> implements $ArtistSearchResultCopyWith<$Res> {
  factory _$ArtistSearchResultCopyWith(_ArtistSearchResult value, $Res Function(_ArtistSearchResult) _then) = __$ArtistSearchResultCopyWithImpl;
@override @useResult
$Res call({
 String provider, String providerArtistId, String name, String? imageUrl, String? genre
});




}
/// @nodoc
class __$ArtistSearchResultCopyWithImpl<$Res>
    implements _$ArtistSearchResultCopyWith<$Res> {
  __$ArtistSearchResultCopyWithImpl(this._self, this._then);

  final _ArtistSearchResult _self;
  final $Res Function(_ArtistSearchResult) _then;

/// Create a copy of ArtistSearchResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? provider = null,Object? providerArtistId = null,Object? name = null,Object? imageUrl = freezed,Object? genre = freezed,}) {
  return _then(_ArtistSearchResult(
provider: null == provider ? _self.provider : provider // ignore: cast_nullable_to_non_nullable
as String,providerArtistId: null == providerArtistId ? _self.providerArtistId : providerArtistId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,genre: freezed == genre ? _self.genre : genre // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$Genre {

 String get name; String? get imageUrl;
/// Create a copy of Genre
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GenreCopyWith<Genre> get copyWith => _$GenreCopyWithImpl<Genre>(this as Genre, _$identity);

  /// Serializes this Genre to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Genre&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,imageUrl);

@override
String toString() {
  return 'Genre(name: $name, imageUrl: $imageUrl)';
}


}

/// @nodoc
abstract mixin class $GenreCopyWith<$Res>  {
  factory $GenreCopyWith(Genre value, $Res Function(Genre) _then) = _$GenreCopyWithImpl;
@useResult
$Res call({
 String name, String? imageUrl
});




}
/// @nodoc
class _$GenreCopyWithImpl<$Res>
    implements $GenreCopyWith<$Res> {
  _$GenreCopyWithImpl(this._self, this._then);

  final Genre _self;
  final $Res Function(Genre) _then;

/// Create a copy of Genre
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? imageUrl = freezed,}) {
  return _then(Genre(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [Genre].
extension GenrePatterns on Genre {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Genre value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Genre() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Genre value)  $default,){
final _that = this;
switch (_that) {
case _Genre():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Genre value)?  $default,){
final _that = this;
switch (_that) {
case _Genre() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String? imageUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Genre() when $default != null:
return $default(_that.name,_that.imageUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String? imageUrl)  $default,) {final _that = this;
switch (_that) {
case _Genre():
return $default(_that.name,_that.imageUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String? imageUrl)?  $default,) {final _that = this;
switch (_that) {
case _Genre() when $default != null:
return $default(_that.name,_that.imageUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Genre implements Genre {
  const _Genre({required this.name, this.imageUrl});
  factory _Genre.fromJson(Map<String, dynamic> json) => _$GenreFromJson(json);

@override final  String name;
@override final  String? imageUrl;

/// Create a copy of Genre
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GenreCopyWith<_Genre> get copyWith => __$GenreCopyWithImpl<_Genre>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GenreToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Genre&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,imageUrl);

@override
String toString() {
  return 'Genre(name: $name, imageUrl: $imageUrl)';
}


}

/// @nodoc
abstract mixin class _$GenreCopyWith<$Res> implements $GenreCopyWith<$Res> {
  factory _$GenreCopyWith(_Genre value, $Res Function(_Genre) _then) = __$GenreCopyWithImpl;
@override @useResult
$Res call({
 String name, String? imageUrl
});




}
/// @nodoc
class __$GenreCopyWithImpl<$Res>
    implements _$GenreCopyWith<$Res> {
  __$GenreCopyWithImpl(this._self, this._then);

  final _Genre _self;
  final $Res Function(_Genre) _then;

/// Create a copy of Genre
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? imageUrl = freezed,}) {
  return _then(_Genre(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CatalogSong {

 String get id; String get title; String? get artistName; String? get album; String? get genre; String? get artworkUrl; String? get previewUrl;
/// Create a copy of CatalogSong
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CatalogSongCopyWith<CatalogSong> get copyWith => _$CatalogSongCopyWithImpl<CatalogSong>(this as CatalogSong, _$identity);

  /// Serializes this CatalogSong to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CatalogSong&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.artistName, artistName) || other.artistName == artistName)&&(identical(other.album, album) || other.album == album)&&(identical(other.genre, genre) || other.genre == genre)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.previewUrl, previewUrl) || other.previewUrl == previewUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,artistName,album,genre,artworkUrl,previewUrl);

@override
String toString() {
  return 'CatalogSong(id: $id, title: $title, artistName: $artistName, album: $album, genre: $genre, artworkUrl: $artworkUrl, previewUrl: $previewUrl)';
}


}

/// @nodoc
abstract mixin class $CatalogSongCopyWith<$Res>  {
  factory $CatalogSongCopyWith(CatalogSong value, $Res Function(CatalogSong) _then) = _$CatalogSongCopyWithImpl;
@useResult
$Res call({
 String id, String title, String? artistName, String? album, String? genre, String? artworkUrl, String? previewUrl
});




}
/// @nodoc
class _$CatalogSongCopyWithImpl<$Res>
    implements $CatalogSongCopyWith<$Res> {
  _$CatalogSongCopyWithImpl(this._self, this._then);

  final CatalogSong _self;
  final $Res Function(CatalogSong) _then;

/// Create a copy of CatalogSong
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? artistName = freezed,Object? album = freezed,Object? genre = freezed,Object? artworkUrl = freezed,Object? previewUrl = freezed,}) {
  return _then(CatalogSong(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artistName: freezed == artistName ? _self.artistName : artistName // ignore: cast_nullable_to_non_nullable
as String?,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,genre: freezed == genre ? _self.genre : genre // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,previewUrl: freezed == previewUrl ? _self.previewUrl : previewUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [CatalogSong].
extension CatalogSongPatterns on CatalogSong {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CatalogSong value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CatalogSong() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CatalogSong value)  $default,){
final _that = this;
switch (_that) {
case _CatalogSong():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CatalogSong value)?  $default,){
final _that = this;
switch (_that) {
case _CatalogSong() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  String? artistName,  String? album,  String? genre,  String? artworkUrl,  String? previewUrl)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CatalogSong() when $default != null:
return $default(_that.id,_that.title,_that.artistName,_that.album,_that.genre,_that.artworkUrl,_that.previewUrl);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  String? artistName,  String? album,  String? genre,  String? artworkUrl,  String? previewUrl)  $default,) {final _that = this;
switch (_that) {
case _CatalogSong():
return $default(_that.id,_that.title,_that.artistName,_that.album,_that.genre,_that.artworkUrl,_that.previewUrl);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  String? artistName,  String? album,  String? genre,  String? artworkUrl,  String? previewUrl)?  $default,) {final _that = this;
switch (_that) {
case _CatalogSong() when $default != null:
return $default(_that.id,_that.title,_that.artistName,_that.album,_that.genre,_that.artworkUrl,_that.previewUrl);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CatalogSong implements CatalogSong {
  const _CatalogSong({required this.id, required this.title, this.artistName, this.album, this.genre, this.artworkUrl, this.previewUrl});
  factory _CatalogSong.fromJson(Map<String, dynamic> json) => _$CatalogSongFromJson(json);

@override final  String id;
@override final  String title;
@override final  String? artistName;
@override final  String? album;
@override final  String? genre;
@override final  String? artworkUrl;
@override final  String? previewUrl;

/// Create a copy of CatalogSong
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CatalogSongCopyWith<_CatalogSong> get copyWith => __$CatalogSongCopyWithImpl<_CatalogSong>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CatalogSongToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CatalogSong&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.artistName, artistName) || other.artistName == artistName)&&(identical(other.album, album) || other.album == album)&&(identical(other.genre, genre) || other.genre == genre)&&(identical(other.artworkUrl, artworkUrl) || other.artworkUrl == artworkUrl)&&(identical(other.previewUrl, previewUrl) || other.previewUrl == previewUrl));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,title,artistName,album,genre,artworkUrl,previewUrl);

@override
String toString() {
  return 'CatalogSong(id: $id, title: $title, artistName: $artistName, album: $album, genre: $genre, artworkUrl: $artworkUrl, previewUrl: $previewUrl)';
}


}

/// @nodoc
abstract mixin class _$CatalogSongCopyWith<$Res> implements $CatalogSongCopyWith<$Res> {
  factory _$CatalogSongCopyWith(_CatalogSong value, $Res Function(_CatalogSong) _then) = __$CatalogSongCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, String? artistName, String? album, String? genre, String? artworkUrl, String? previewUrl
});




}
/// @nodoc
class __$CatalogSongCopyWithImpl<$Res>
    implements _$CatalogSongCopyWith<$Res> {
  __$CatalogSongCopyWithImpl(this._self, this._then);

  final _CatalogSong _self;
  final $Res Function(_CatalogSong) _then;

/// Create a copy of CatalogSong
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? artistName = freezed,Object? album = freezed,Object? genre = freezed,Object? artworkUrl = freezed,Object? previewUrl = freezed,}) {
  return _then(_CatalogSong(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,artistName: freezed == artistName ? _self.artistName : artistName // ignore: cast_nullable_to_non_nullable
as String?,album: freezed == album ? _self.album : album // ignore: cast_nullable_to_non_nullable
as String?,genre: freezed == genre ? _self.genre : genre // ignore: cast_nullable_to_non_nullable
as String?,artworkUrl: freezed == artworkUrl ? _self.artworkUrl : artworkUrl // ignore: cast_nullable_to_non_nullable
as String?,previewUrl: freezed == previewUrl ? _self.previewUrl : previewUrl // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ImportedPlaylist {

 String get id; String get name; String? get imageUrl; List<CatalogSong> get songs;
/// Create a copy of ImportedPlaylist
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ImportedPlaylistCopyWith<ImportedPlaylist> get copyWith => _$ImportedPlaylistCopyWithImpl<ImportedPlaylist>(this as ImportedPlaylist, _$identity);

  /// Serializes this ImportedPlaylist to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ImportedPlaylist&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&const DeepCollectionEquality().equals(other.songs, songs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,imageUrl,const DeepCollectionEquality().hash(songs));

@override
String toString() {
  return 'ImportedPlaylist(id: $id, name: $name, imageUrl: $imageUrl, songs: $songs)';
}


}

/// @nodoc
abstract mixin class $ImportedPlaylistCopyWith<$Res>  {
  factory $ImportedPlaylistCopyWith(ImportedPlaylist value, $Res Function(ImportedPlaylist) _then) = _$ImportedPlaylistCopyWithImpl;
@useResult
$Res call({
 String id, String name, String? imageUrl, List<CatalogSong> songs
});




}
/// @nodoc
class _$ImportedPlaylistCopyWithImpl<$Res>
    implements $ImportedPlaylistCopyWith<$Res> {
  _$ImportedPlaylistCopyWithImpl(this._self, this._then);

  final ImportedPlaylist _self;
  final $Res Function(ImportedPlaylist) _then;

/// Create a copy of ImportedPlaylist
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? imageUrl = freezed,Object? songs = null,}) {
  return _then(ImportedPlaylist(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,songs: null == songs ? _self.songs : songs // ignore: cast_nullable_to_non_nullable
as List<CatalogSong>,
  ));
}

}


/// Adds pattern-matching-related methods to [ImportedPlaylist].
extension ImportedPlaylistPatterns on ImportedPlaylist {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ImportedPlaylist value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ImportedPlaylist() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ImportedPlaylist value)  $default,){
final _that = this;
switch (_that) {
case _ImportedPlaylist():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ImportedPlaylist value)?  $default,){
final _that = this;
switch (_that) {
case _ImportedPlaylist() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String? imageUrl,  List<CatalogSong> songs)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ImportedPlaylist() when $default != null:
return $default(_that.id,_that.name,_that.imageUrl,_that.songs);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String? imageUrl,  List<CatalogSong> songs)  $default,) {final _that = this;
switch (_that) {
case _ImportedPlaylist():
return $default(_that.id,_that.name,_that.imageUrl,_that.songs);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String? imageUrl,  List<CatalogSong> songs)?  $default,) {final _that = this;
switch (_that) {
case _ImportedPlaylist() when $default != null:
return $default(_that.id,_that.name,_that.imageUrl,_that.songs);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ImportedPlaylist implements ImportedPlaylist {
  const _ImportedPlaylist({required this.id, required this.name, this.imageUrl, required  List<CatalogSong> songs}): _songs = songs;
  factory _ImportedPlaylist.fromJson(Map<String, dynamic> json) => _$ImportedPlaylistFromJson(json);

@override final  String id;
@override final  String name;
@override final  String? imageUrl;
 final  List<CatalogSong> _songs;
@override List<CatalogSong> get songs {
  if (_songs is EqualUnmodifiableListView) return _songs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_songs);
}


/// Create a copy of ImportedPlaylist
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ImportedPlaylistCopyWith<_ImportedPlaylist> get copyWith => __$ImportedPlaylistCopyWithImpl<_ImportedPlaylist>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ImportedPlaylistToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ImportedPlaylist&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.imageUrl, imageUrl) || other.imageUrl == imageUrl)&&const DeepCollectionEquality().equals(other._songs, _songs));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,imageUrl,const DeepCollectionEquality().hash(_songs));

@override
String toString() {
  return 'ImportedPlaylist(id: $id, name: $name, imageUrl: $imageUrl, songs: $songs)';
}


}

/// @nodoc
abstract mixin class _$ImportedPlaylistCopyWith<$Res> implements $ImportedPlaylistCopyWith<$Res> {
  factory _$ImportedPlaylistCopyWith(_ImportedPlaylist value, $Res Function(_ImportedPlaylist) _then) = __$ImportedPlaylistCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String? imageUrl, List<CatalogSong> songs
});




}
/// @nodoc
class __$ImportedPlaylistCopyWithImpl<$Res>
    implements _$ImportedPlaylistCopyWith<$Res> {
  __$ImportedPlaylistCopyWithImpl(this._self, this._then);

  final _ImportedPlaylist _self;
  final $Res Function(_ImportedPlaylist) _then;

/// Create a copy of ImportedPlaylist
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? imageUrl = freezed,Object? songs = null,}) {
  return _then(_ImportedPlaylist(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,imageUrl: freezed == imageUrl ? _self.imageUrl : imageUrl // ignore: cast_nullable_to_non_nullable
as String?,songs: null == songs ? _self._songs : songs // ignore: cast_nullable_to_non_nullable
as List<CatalogSong>,
  ));
}


}

// dart format on
