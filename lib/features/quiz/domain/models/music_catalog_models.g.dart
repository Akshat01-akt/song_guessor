// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'music_catalog_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ArtistSearchResult _$ArtistSearchResultFromJson(Map<String, dynamic> json) =>
    _ArtistSearchResult(
      provider: json['provider'] as String,
      providerArtistId: json['provider_artist_id'] as String,
      name: json['name'] as String,
      imageUrl: json['image_url'] as String?,
      genre: json['genre'] as String?,
    );

Map<String, dynamic> _$ArtistSearchResultToJson(_ArtistSearchResult instance) =>
    <String, dynamic>{
      'provider': instance.provider,
      'provider_artist_id': instance.providerArtistId,
      'name': instance.name,
      'image_url': instance.imageUrl,
      'genre': instance.genre,
    };

_Genre _$GenreFromJson(Map<String, dynamic> json) => _Genre(
  name: json['name'] as String,
  imageUrl: json['image_url'] as String?,
);

Map<String, dynamic> _$GenreToJson(_Genre instance) => <String, dynamic>{
  'name': instance.name,
  'image_url': instance.imageUrl,
};

_CatalogSong _$CatalogSongFromJson(Map<String, dynamic> json) => _CatalogSong(
  id: json['id'] as String,
  title: json['title'] as String,
  artistName: json['artist_name'] as String?,
  album: json['album'] as String?,
  genre: json['genre'] as String?,
  artworkUrl: json['artwork_url'] as String?,
  previewUrl: json['preview_url'] as String?,
);

Map<String, dynamic> _$CatalogSongToJson(_CatalogSong instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'artist_name': instance.artistName,
      'album': instance.album,
      'genre': instance.genre,
      'artwork_url': instance.artworkUrl,
      'preview_url': instance.previewUrl,
    };

_ImportedPlaylist _$ImportedPlaylistFromJson(Map<String, dynamic> json) =>
    _ImportedPlaylist(
      id: json['id'] as String,
      name: json['name'] as String,
      imageUrl: json['image_url'] as String?,
      songs: (json['songs'] as List<dynamic>)
          .map((e) => CatalogSong.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$ImportedPlaylistToJson(_ImportedPlaylist instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'image_url': instance.imageUrl,
      'songs': instance.songs,
    };
