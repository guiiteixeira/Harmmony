import 'package:flutter_test/flutter_test.dart';
import 'package:harmmony/models/video.dart';
import 'package:harmmony/services/demo_services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('DemoPlaylistsRepository', () {
    test('seeds two playlists with playable queues', () async {
      final repository = DemoPlaylistsRepository();
      final playlists = await repository.getPlaylists(
        DemoAuthService.demoUserId,
      );
      expect(playlists.length, 2);
      for (final playlist in playlists) {
        expect(playlist.queue, isNotEmpty);
        expect(playlist.currentVideo, isNotNull);
        for (final video in playlist.queue) {
          expect(video.id.length, 11); // real-format YouTube id
          expect(video.thumbnailUrl, contains(video.id));
        }
      }
    });

    test('created playlists and added songs persist locally', () async {
      final repository = DemoPlaylistsRepository();
      final created = await repository.createPlaylist(
        'Minha demo',
        DemoAuthService.demoUserId,
      );
      const video = Video(id: 'dQw4w9WgXcQ', title: 'Rick', thumbnailUrl: '');
      expect(await repository.addVideoToPlaylist(created.id, video), isTrue);

      // A fresh repository instance reads the same local storage.
      final reloaded = await DemoPlaylistsRepository().getPlaylist(created.id);
      expect(reloaded?.name, 'Minha demo');
      expect(reloaded?.queue.single.id, 'dQw4w9WgXcQ');
      expect(reloaded?.nextId, 1);
    });

    test('adding to an unknown playlist code returns false', () async {
      final repository = DemoPlaylistsRepository();
      expect(
        await repository.addVideoToPlaylist(
          'nao-existe',
          const Video(id: 'x', title: 'X', thumbnailUrl: ''),
        ),
        isFalse,
      );
    });

    test('savePlaylist persists nextSong', () async {
      final repository = DemoPlaylistsRepository();
      final playlist = (await repository.getPlaylists(
        DemoAuthService.demoUserId,
      )).first;
      playlist.advanceToNextSong();
      await repository.savePlaylist(playlist);

      final reloaded = await DemoPlaylistsRepository().getPlaylist(playlist.id);
      expect(reloaded?.nextSong, 1);
    });
  });

  group('Demo search', () {
    test('filters the seeded catalog by title, case-insensitive', () {
      final results = DemoPlaylistsRepository.searchCatalog('queen');
      expect(results.length, 1);
      expect(results.single.title, contains('Bohemian Rhapsody'));
    });

    test('empty query returns the whole catalog', () {
      expect(
        DemoPlaylistsRepository.searchCatalog('  ').length,
        DemoPlaylistsRepository.seedCatalog.length,
      );
    });

    test('unknown term returns nothing', () {
      expect(DemoPlaylistsRepository.searchCatalog('zzzz-nada'), isEmpty);
    });
  });
}
