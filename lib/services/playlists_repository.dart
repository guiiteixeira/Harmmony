import '../models/playlist.dart';
import '../models/video.dart';

/// Playlist data access, abstracted so screens never call Firebase
/// directly.
///
/// Implemented by `FirebasePlaylistsRepository` (Realtime Database
/// `Playlists` node, field names preserved from 2020) and
/// `DemoPlaylistsRepository` (seeded playlists persisted locally in
/// shared_preferences).
abstract class PlaylistsRepository {
  /// Playlists owned by [userId].
  Future<List<Playlist>> getPlaylists(String userId);

  /// Creates an empty playlist and returns it (with its id/code).
  Future<Playlist> createPlaylist(String name, String userId);

  /// One playlist by id/code — this is how a friend adds songs to a
  /// shared playlist. Null when it does not exist.
  Future<Playlist?> getPlaylist(String playlistId);

  /// Persists the whole playlist (name, queue, nextId, nextSong).
  Future<void> savePlaylist(Playlist playlist);

  /// Adds [video] to the playlist with [playlistId] (own or shared by
  /// code). Returns false when the playlist does not exist.
  Future<bool> addVideoToPlaylist(String playlistId, Video video);
}
