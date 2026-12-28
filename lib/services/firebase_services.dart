import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../models/playlist.dart';
import '../models/video.dart';
import 'app_mode.dart';
import 'auth_service.dart';
import 'playlists_repository.dart';

/// Firebase Auth + Firestore `user` collection, as in 2020.
///
/// One deliberate change from 2020: registration no longer does an
/// unauthenticated Firestore query to check for a duplicate email before
/// creating the account (strict Firestore rules reject that query, which
/// broke sign-up). Firebase Auth itself reports `email-already-in-use`.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  AppMode get mode => AppMode.firebase;

  AppUser _toAppUser(User user, {String? name}) =>
      AppUser(id: user.uid, mode: AppMode.firebase, name: name);

  @override
  Future<AppUser?> currentUser() async {
    final user = _auth.currentUser;
    return user == null ? null : _toAppUser(user);
  }

  @override
  Future<AppUser> signIn(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _toAppUser(credential.user!);
  }

  @override
  Future<AppUser> signUp(String name, String email, String password) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await _firestore.collection('user').doc(user.uid).set(<String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
    });
    return _toAppUser(user, name: name.trim());
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<String?> getUserName(String userId) async {
    try {
      final doc = await _firestore.collection('user').doc(userId).get();
      return doc.data()?['name'] as String?;
    } catch (_) {
      return null;
    }
  }
}

/// Realtime Database `Playlists` node, field names preserved from 2020.
class FirebasePlaylistsRepository implements PlaylistsRepository {
  FirebasePlaylistsRepository({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;

  final FirebaseDatabase _database;

  DatabaseReference get _playlists => _database.ref('Playlists');

  @override
  Future<List<Playlist>> getPlaylists(String userId) async {
    final snapshot = await _playlists
        .orderByChild('user')
        .equalTo(userId)
        .get();
    return parsePlaylistsSnapshot(snapshot.value);
  }

  /// Parses the value of the `Playlists` node (a map of id -> playlist),
  /// tolerating null and malformed entries. Pure, so it is unit-testable
  /// without Firebase.
  static List<Playlist> parsePlaylistsSnapshot(Object? value) {
    if (value is! Map) return const <Playlist>[];
    final playlists = <Playlist>[];
    value.forEach((key, entry) {
      if (entry is Map) {
        playlists.add(Playlist.fromDatabaseMap(key.toString(), entry));
      }
    });
    playlists.sort((a, b) => a.creationDate.compareTo(b.creationDate));
    return playlists;
  }

  @override
  Future<Playlist> createPlaylist(String name, String userId) async {
    final ref = _playlists.push();
    final playlist = Playlist(id: ref.key!, name: name, user: userId);
    await ref.set(playlist.toDatabaseMap());
    return playlist;
  }

  @override
  Future<Playlist?> getPlaylist(String playlistId) async {
    if (playlistId.trim().isEmpty) return null;
    final snapshot = await _playlists.child(playlistId.trim()).get();
    final value = snapshot.value;
    if (value is! Map) return null;
    return Playlist.fromDatabaseMap(playlistId.trim(), value);
  }

  @override
  Future<void> savePlaylist(Playlist playlist) {
    return _playlists.child(playlist.id).set(playlist.toDatabaseMap());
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
