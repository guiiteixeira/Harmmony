import 'package:flutter_test/flutter_test.dart';
import 'package:harmmony/services/app_mode.dart';
import 'package:harmmony/services/firebase_services.dart';

void main() {
  group('resolveLaunch', () {
    test('forced demo always goes to demo home', () {
      expect(
        resolveLaunch(
          forceDemo: true,
          firebaseAvailable: true,
          hasFirebaseUser: true,
        ),
        LaunchDestination.demoHome,
      );
    });

    test('signed-in Firebase user goes home', () {
      expect(
        resolveLaunch(
          forceDemo: false,
          firebaseAvailable: true,
          hasFirebaseUser: true,
        ),
        LaunchDestination.firebaseHome,
      );
    });

    test('no user goes to login', () {
      expect(
        resolveLaunch(
          forceDemo: false,
          firebaseAvailable: true,
          hasFirebaseUser: false,
        ),
        LaunchDestination.login,
      );
    });

    test('Firebase unavailable goes to login (demo entry lives there)', () {
      expect(
        resolveLaunch(
          forceDemo: false,
          firebaseAvailable: false,
          hasFirebaseUser: false,
        ),
        LaunchDestination.login,
      );
    });
  });

  group('FirebasePlaylistsRepository.parsePlaylistsSnapshot', () {
    test('null snapshot (no playlists yet) is an empty list', () {
      expect(FirebasePlaylistsRepository.parsePlaylistsSnapshot(null), isEmpty);
    });

    test('parses and sorts playlists by creation date', () {
      final playlists = FirebasePlaylistsRepository.parsePlaylistsSnapshot(
        <dynamic, dynamic>{
          'b': <dynamic, dynamic>{
            'name': 'Segunda',
            'user': 'u1',
            'creationDate': 2000,
            'queue': <dynamic>[],
          },
          'a': <dynamic, dynamic>{
            'name': 'Primeira',
            'user': 'u1',
            'creationDate': 1000,
          },
          'lixo': 'not-a-map',
        },
      );
      expect(playlists.map((p) => p.id), ['a', 'b']);
      expect(playlists.first.queue, isEmpty);
    });
  });
}
