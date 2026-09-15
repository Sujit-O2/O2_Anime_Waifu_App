import 'package:flutter/widgets.dart';

class OnAudioQuery {
  Future<List<SongModel>> querySongs({SongSortType? sortType, OrderType? orderType, UriType? uriType, bool? ignoreCase, List<String>? extensions}) async => [];
  Future<List<AlbumModel>> queryAlbums({AlbumSortType? sortType, OrderType? orderType, bool? ignoreCase}) async => [];
  Future<List<ArtistModel>> queryArtists({ArtistSortType? sortType, OrderType? orderType, bool? ignoreCase}) async => [];
  Future<List<PlaylistModel>> queryPlaylists({bool? ignoreCase}) async => [];
  Future<List<SongModel>> queryAlbumSongs(int albumId, {SongSortType? sortType, OrderType? orderType}) async => [];
}

class SongModel {
  final int id;
  final String title;
  final String? artist;
  final String? album;
  final String? data;
  final String? uri;
  final int? duration;
  final int? size;
  final bool? isFavorite;
  final int? artistId;
  final int? albumId;
  final DateTime? dateAdded;
  final DateTime? dateModified;
  const SongModel({required this.id, required this.title, this.artist, this.album, this.data, this.uri, this.duration, this.size, this.isFavorite, this.artistId, this.albumId, this.dateAdded, this.dateModified});
  bool get isMusic => data?.endsWith('.mp3') == true || data?.endsWith('.flac') == true || data?.endsWith('.wav') == true;
}

class AlbumModel {
  final int id;
  final String album;
  final String? artist;
  final int? numSongs;
  const AlbumModel({required this.id, required this.album, this.artist, this.numSongs});
}

class ArtistModel {
  final int id;
  final String artist;
  final int? numberOfAlbums;
  final int? numberOfTracks;
  const ArtistModel({required this.id, required this.artist, this.numberOfAlbums, this.numberOfTracks});
}

class PlaylistModel {
  final int id;
  final String playlist;
  final int? dateAdded;
  const PlaylistModel({required this.id, required this.playlist, this.dateAdded});
}

enum SongSortType { TITLE, title, artist, album, dateAdded, duration, size }
enum AlbumSortType { ALBUM, album, artist, numSongs }
enum ArtistSortType { ARTIST, artist, numAlbums, numSongs }
enum OrderType { ASC_OR_SMALLER, ascOrGreater, DESC_OR_LESSER, descOrLesser }
enum UriType { CONTENT, content, FILE, file, REMOTE, remote, EXTERNAL, external }

enum ArtworkType { AUDIO, ALBUM, ARTIST, OTHER }

class QueryArtworkWidget extends StatelessWidget {
  final int id;
  final ArtworkType type;
  final bool? temporaryArtWorkEnabled;
  final Widget? nullWidget;
  final Widget? nullArtworkWidget;
  final BorderRadius? artworkBorder;
  final BoxFit? artworkFit;
  final double? artworkSize;
  final double? artworkWidth;
  final double? artworkHeight;
  final double? artworkScale;
  final double? artworkBorderWidth;
  final Color? artworkBorderStrokeColor;
  const QueryArtworkWidget({super.key, required this.id, required this.type, this.temporaryArtWorkEnabled, this.nullWidget, this.nullArtworkWidget, this.artworkBorder, this.artworkFit, this.artworkSize, this.artworkWidth, this.artworkHeight, this.artworkScale, this.artworkBorderWidth, this.artworkBorderStrokeColor});
  @override
  Widget build(BuildContext context) => nullArtworkWidget ?? nullWidget ?? const SizedBox.shrink();
}
