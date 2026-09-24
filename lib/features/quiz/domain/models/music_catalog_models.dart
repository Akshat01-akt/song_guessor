import 'package:freezed_annotation/freezed_annotation.dart';

part 'music_catalog_models.freezed.dart';
part 'music_catalog_models.g.dart';

/// A candidate artist from GET /artists/search — not yet imported into our
/// catalog, so it only carries what the provider's search response gives us.
@freezed
abstract class ArtistSearchResult with _$ArtistSearchResult {
  const factory ArtistSearchResult({
    required String provider,
    required String providerArtistId,
    required String name,
    String? imageUrl,
    String? genre,
  }) = _ArtistSearchResult;

  factory ArtistSearchResult.fromJson(Map<String, dynamic> json) =>
      _$ArtistSearchResultFromJson(json);
}

/// A genre from GET /genres, used as-is (by name) in a genre-quiz request.
@freezed
abstract class Genre with _$Genre {
  const factory Genre({required String name, String? imageUrl}) = _Genre;

  factory Genre.fromJson(Map<String, dynamic> json) => _$GenreFromJson(json);
}

/// A song already in our catalog (imported from a provider) — used for the
/// track list of an imported playlist.
@freezed
abstract class CatalogSong with _$CatalogSong {
  const factory CatalogSong({
    required String id,
    required String title,
    String? artistName,
    String? album,
    String? genre,
    String? artworkUrl,
    String? previewUrl,
  }) = _CatalogSong;

  factory CatalogSong.fromJson(Map<String, dynamic> json) => _$CatalogSongFromJson(json);
}

/// Result of POST /playlists/import.
@freezed
abstract class ImportedPlaylist with _$ImportedPlaylist {
  const factory ImportedPlaylist({
    required String id,
    required String name,
    String? imageUrl,
    required List<CatalogSong> songs,
  }) = _ImportedPlaylist;

  factory ImportedPlaylist.fromJson(Map<String, dynamic> json) =>
      _$ImportedPlaylistFromJson(json);
}
