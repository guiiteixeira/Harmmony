import 'package:flutter_test/flutter_test.dart';
import 'package:harmmony/models/playlist.dart';
import 'package:harmmony/models/video.dart';

void main() {
  group('Video.fromMap', () {
    test('parses a YouTube search item (id as map)', () {
      final video = Video.fromMap(<String, dynamic>{
        'id': <String, dynamic>{'kind': 'youtube#video', 'videoId': 'abc123'},
        'snippet': <String, dynamic>{
          'title': 'Uma música',
          'thumbnails': <String, dynamic>{
            'high': <String, dynamic>{'url': 'https://img/high.jpg'},
            'default': <String, dynamic>{'url': 'https://img/default.jpg'},
          },
        },
      });
      expect(video.id, 'abc123');
      expect(video.title, 'Uma música');
      expect(video.thumbnailUrl, 'https://img/high.jpg');
    });

    test('parses a videos item (id as string) and falls back thumbnails', () {
      final video = Video.fromMap(<String, dynamic>{
        'id': 'xyz789',
        'snippet': <String, dynamic>{
          'title': 'Outra música',
          'thumbnails': <String, dynamic>{
            'medium': <String, dynamic>{'url': 'https://img/medium.jpg'},
          },
        },
      });
      expect(video.id, 'xyz789');
      expect(video.thumbnailUrl, 'https://img/medium.jpg');
    });

    test('derives thumbnail from id when the API omits thumbnails', () {
      final video = Video.fromMap(<String, dynamic>{
        'id': <String, dynamic>{'videoId': 'dQw4w9WgXcQ'},
        'snippet': <String, dynamic>{'title': 'Sem thumb'},
      });
      expect(
        video.thumbnailUrl,
        'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
      );
    });

    test('stored map round-trips through toMap', () {
      const video = Video(id: 'a', title: 'T', thumbnailUrl: 'u');
      expect(Video.fromStoredMap(video.toMap()), video);
    });
  });

  group('Playlist queue logic', () {
    Playlist playlistWith(int songs, {int nextSong = 0}) => Playlist(
      id: 'p1',
      name: 'Teste',
      user: 'u1',
      queue: List<Video>.generate(
        songs,
        (i) => Video(id: 'v$i', title: 'Song $i', thumbnailUrl: ''),
      ),
      nextId: songs,
      nextSong: nextSong,
    );

    test('currentVideo returns the song at nextSong', () {
      expect(playlistWith(3, nextSong: 1).currentVideo?.id, 'v1');
    });

    test('empty queue has no current video and advancing is safe', () {
      final playlist = playlistWith(0);
      expect(playlist.currentVideo, isNull);
      expect(playlist.advanceToNextSong(), isNull);
      expect(playlist.nextSong, 0);
    });

    test('one-song playlist: opening it does not overflow the queue', () {
      // Regression: 2020 incremented nextSong before indexing, so a
      // one-song playlist crashed on open.
      final playlist = playlistWith(1);
      expect(playlist.currentVideo?.id, 'v0');
      expect(playlist.advanceToNextSong()?.id, 'v0');
      expect(playlist.nextSong, 0);
    });

    test('stale nextSong larger than the queue is normalized, not fatal', () {
      // Regression for the last 2020 commit ("erro de id maior que o
      // tamanho da fila").
      final playlist = playlistWith(3, nextSong: 7);
      expect(playlist.currentVideo?.id, 'v1'); // 7 % 3
      expect(playlist.nextSong, 1);
    });

    test('advance wraps from the last song back to the first', () {
      final playlist = playlistWith(3, nextSong: 2);
      expect(playlist.advanceToNextSong()?.id, 'v0');
      expect(playlist.nextSong, 0);
    });

    test('addToQueue appends and counts nextId', () {
      final playlist = playlistWith(1);
      playlist.addToQueue(
        const Video(id: 'new', title: 'Nova', thumbnailUrl: ''),
      );
      expect(playlist.queue.length, 2);
      expect(playlist.queue.last.id, 'new');
      expect(playlist.nextId, 2);
    });
  });

  group('Playlist database mapping', () {
    test('fromDatabaseMap parses the 2020 Realtime Database shape', () {
      final playlist = Playlist.fromDatabaseMap('key1', <dynamic, dynamic>{
        'name': 'Minha playlist',
        'user': 'uid1',
        'nextId': 2,
        'nextSong': 1,
        'creationDate': 1599000000000,
        'queue': <dynamic>[
          <dynamic, dynamic>{'id': 'a', 'title': 'A', 'thumbnailUrl': 'ua'},
          <dynamic, dynamic>{'id': 'b', 'title': 'B', 'thumbnailUrl': 'ub'},
        ],
      });
      expect(playlist.id, 'key1');
      expect(playlist.name, 'Minha playlist');
      expect(playlist.queue.map((v) => v.id), ['a', 'b']);
      expect(playlist.nextSong, 1);
      expect(playlist.getCreationDate(), 1599000000000);
    });

    test('queue stored as a numeric-keyed map keeps its order', () {
      final playlist = Playlist.fromDatabaseMap('key2', <dynamic, dynamic>{
        'name': 'Mapa',
        'user': 'uid1',
        'queue': <dynamic, dynamic>{
          '2': <dynamic, dynamic>{'id': 'c', 'title': 'C', 'thumbnailUrl': ''},
          '0': <dynamic, dynamic>{'id': 'a', 'title': 'A', 'thumbnailUrl': ''},
          '10': <dynamic, dynamic>{'id': 'k', 'title': 'K', 'thumbnailUrl': ''},
          '1': <dynamic, dynamic>{'id': 'b', 'title': 'B', 'thumbnailUrl': ''},
        },
      });
      expect(playlist.queue.map((v) => v.id), ['a', 'b', 'c', 'k']);
    });

    test('missing fields default instead of crashing', () {
      final playlist = Playlist.fromDatabaseMap('key3', <dynamic, dynamic>{});
      expect(playlist.queue, isEmpty);
      expect(playlist.nextId, 0);
      expect(playlist.nextSong, 0);
    });

    test('toDatabaseMap round-trips', () {
      final original = Playlist(
        id: 'key4',
        name: 'Round trip',
        user: 'uid9',
        queue: const [Video(id: 'a', title: 'A', thumbnailUrl: 'ua')],
        nextId: 5,
        nextSong: 0,
        creationDate: DateTime.fromMillisecondsSinceEpoch(1599000000000),
      );
      final restored = Playlist.fromDatabaseMap(
        original.id,
        original.toDatabaseMap(),
      );
      expect(restored.name, original.name);
      expect(restored.user, original.user);
      expect(restored.queue, original.queue);
      expect(restored.nextId, 5);
      expect(restored.getCreationDate(), 1599000000000);
    });

    test('creation date formats as dd/MM/yyyy às HH:mm', () {
      final playlist = Playlist(
        id: 'key5',
        name: 'Data',
        user: 'uid1',
        creationDate: DateTime(2020, 9, 1, 19, 30),
      );
      expect(playlist.getCreationDateString(), '01/09/2020 às 19:30');
    });
  });
}
