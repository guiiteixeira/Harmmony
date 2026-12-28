import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/playlist.dart';
import '../models/video.dart';
import 'app_mode.dart';
import 'auth_service.dart';
import 'playlists_repository.dart';

/// Demo-mode auth: no account, no network. Entering demo mode just
/// creates a local session; signing out exits back to the login screen.
class DemoAuthService implements AuthService {
  static const String demoUserId = 'demo-user';
  static const String demoUserName = 'Visitante (demo)';

  bool _active = false;

  @override
  AppMode get mode => AppMode.demo;

  /// Starts a demo session. Called from the "Entrar em modo demo" button.
  AppUser enterDemo() {
    _active = true;
    return const AppUser(
      id: demoUserId,
      mode: AppMode.demo,
      name: demoUserName,
    );
  }

  @override
  Future<AppUser?> currentUser() async => _active ? enterDemo() : null;

  @override
  Future<AppUser> signIn(String email, String password) async => enterDemo();

  @override
  Future<AppUser> signUp(String name, String email, String password) async =>
      enterDemo();

  @override
  Future<void> signOut() async {
    _active = false;
  }

  @override
  Future<String?> getUserName(String userId) async => demoUserName;
}

/// Demo-mode data: seeded playlists whose queues hold real YouTube videos
/// (so the player actually plays), persisted locally in
/// shared_preferences. Nothing is ever written to Firebase from demo
/// mode, and search filters the seeded catalog below — no YouTube API
/// key needed.
class DemoPlaylistsRepository implements PlaylistsRepository {
  DemoPlaylistsRepository({Future<SharedPreferences> Function()? preferences})
    : _preferences = preferences ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _preferences;

  static const String playlistsKey = 'demo_playlists';

  static Video _video(String id, String title) => Video(
    id: id,
    title: title,
    thumbnailUrl: 'https://i.ytimg.com/vi/$id/hqdefault.jpg',
  );

  /// Catalog searched in demo mode (well-known videos, real ids).
  static final List<Video> seedCatalog = <Video>[
    _video('dQw4w9WgXcQ', 'Rick Astley - Never Gonna Give You Up'),
    _video('fJ9rUzIMcZQ', 'Queen – Bohemian Rhapsody'),
    _video('hTWKbfoikeg', 'Nirvana - Smells Like Teen Spirit'),
    _video('9bZkp7q19f0', 'PSY - GANGNAM STYLE'),
    _video('kJQP7kiw5Fk', 'Luis Fonsi - Despacito ft. Daddy Yankee'),
    _video('YQHsXMglC9A', 'Adele - Hello'),
    _video('60ItHLz5WEA', 'Alan Walker - Faded'),
    _video('JGwWNGJdvx8', 'Ed Sheeran - Shape of You'),
  ];

  /// Fresh copies of the seeded playlists (callers mutate the queue).
  static List<Playlist> seedPlaylists() {
    final created = DateTime(2020, 9, 1, 19, 30);
    return <Playlist>[
      Playlist(
        id: 'demo-playlist-1',
        name: 'Clássicos (demo)',
        user: DemoAuthService.demoUserId,
        queue: <Video>[seedCatalog[1], seedCatalog[2], seedCatalog[0]],
        nextId: 3,
        nextSong: 0,
        creationDate: created,
      ),
      Playlist(
        id: 'demo-playlist-2',
        name: 'Festa (demo)',
        user: DemoAuthService.demoUserId,
        queue: <Video>[seedCatalog[3], seedCatalog[4], seedCatalog[7]],
        nextId: 3,
        nextSong: 0,
        creationDate: created.add(const Duration(days: 1)),
      ),
    ];
  }

  /// Demo search: case-insensitive title filter over the seeded catalog.
  /// An empty query returns the whole catalog.
  static List<Video> searchCatalog(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return List<Video>.of(seedCatalog);
    return seedCatalog
        .where((video) => video.title.toLowerCase().contains(normalized))
        .toList();
  }

  Future<List<Playlist>> _load() async {
    final prefs = await _preferences();
    final raw = prefs.getString(playlistsKey);
    if (raw == null) {
      final seeded = seedPlaylists();
      await _store(seeded);
      return seeded;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final playlists = decoded.entries
          .map(
            (entry) => Playlist.fromDatabaseMap(
              entry.key,
              entry.value as Map<dynamic, dynamic>,
            ),
          )
          .toList();
      playlists.sort((a, b) => a.creationDate.compareTo(b.creationDate));
      return playlists;
    } catch (_) {
      return seedPlaylists();
    }
  }

  Future<void> _store(List<Playlist> playlists) async {
    final prefs = await _preferences();
    final encoded = jsonEncode(<String, dynamic>{
      for (final playlist in playlists) playlist.id: playlist.toDatabaseMap(),
    });
    await prefs.setString(playlistsKey, encoded);
  }

  @override
  Future<List<Playlist>> getPlaylists(String userId) async {
    final playlists = await _load();
    return playlists.where((playlist) => playlist.user == userId).toList();
  }

  @override
  Future<Playlist> createPlaylist(String name, String userId) async {
    final playlists = await _load();
    final playlist = Playlist(
      id: 'demo-playlist-${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      user: userId,
    );
    playlists.add(playlist);
    await _store(playlists);
    return playlist;
  }

  @override
  Future<Playlist?> getPlaylist(String playlistId) async {
    final playlists = await _load();
    for (final playlist in playlists) {
      if (playlist.id == playlistId.trim()) return playlist;
    }
    return null;
  }

  @override
  Future<void> savePlaylist(Playlist playlist) async {
    final playlists = await _load();
    final index = playlists.indexWhere((p) => p.id == playlist.id);
    if (index >= 0) {
      playlists[index] = playlist;
    } else {
      playlists.add(playlist);
    }
    await _store(playlists);
  }

  @override
  Future<bool> addVideoToPlaylist(String playlistId, Video video) async {
    final playlist = await getPlaylist(playlistId);
    if (playlist == null) return false;
    playlist.addToQueue(video);
    await savePlaylist(playlist);
    return true;
  }
}
