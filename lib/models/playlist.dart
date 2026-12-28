import 'package:intl/intl.dart';

import 'video.dart';

/// A shared playlist: an ordered queue of YouTube videos.
///
/// Field names (`name`, `user`, `nextId`, `nextSong`, `creationDate`,
/// `queue`) are preserved from the 2020 Realtime Database schema under
/// `Playlists/<id>`. [nextSong] is the index of the song that plays next /
/// is currently playing; [nextId] counts how many songs were ever added.
class Playlist {
  Playlist({
    required this.id,
    required this.name,
    required this.user,
    List<Video>? queue,
    this.nextId = 0,
    this.nextSong = 0,
    DateTime? creationDate,
  }) : queue = queue ?? <Video>[],
       creationDate = creationDate ?? DateTime.now();

  String id;
  String name;
  List<Video> queue;
  String user;
  DateTime creationDate;
  int nextId;
  int nextSong;

  // Accessors kept from the 2020 model.
  String getId() => id;
  String getName() => name;
  List<Video> getQueue() => queue;
  String getUser() => user;
  int getCreationDate() => creationDate.millisecondsSinceEpoch;

  String getCreationDateString() {
    final formatter = DateFormat("dd/MM/yyyy 'às' HH:mm");
    return formatter.format(creationDate);
  }

  void setCreationDate(int milliseconds) {
    creationDate = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  }

  /// The video at [nextSong], or null when the queue is empty.
  ///
  /// [nextSong] is normalized first, so a stale index saved by an older
  /// session (the 2020 bug: id larger than the queue size) can never make
  /// this throw a RangeError.
  Video? get currentVideo {
    if (queue.isEmpty) return null;
    normalizeNextSong();
    return queue[nextSong];
  }

  /// Wraps [nextSong] back into the queue bounds.
  void normalizeNextSong() {
    if (queue.isEmpty) {
      nextSong = 0;
    } else if (nextSong < 0 || nextSong >= queue.length) {
      nextSong = nextSong % queue.length;
    }
  }

  /// Advances to the next song, wrapping to the start at the end of the
  /// queue, and returns it (null when the queue is empty).
  Video? advanceToNextSong() {
    if (queue.isEmpty) {
      nextSong = 0;
      return null;
    }
    normalizeNextSong();
    nextSong = (nextSong + 1) % queue.length;
    return queue[nextSong];
  }

  /// Appends [video] to the queue, counting it in [nextId] as the 2020
  /// `salvarPlaylist` did on every add.
  void addToQueue(Video video) {
    queue.add(video);
    nextId += 1;
  }

  /// Parses a playlist stored under `Playlists/<id>` in the Realtime
  /// Database (or in demo-mode local persistence, same shape).
  ///
  /// The queue may come back as a list or as a map with numeric-string
  /// keys — Firebase converts sparse lists to maps — and any field may be
  /// missing in old records.
  factory Playlist.fromDatabaseMap(String id, Map<dynamic, dynamic> map) {
    final videos = <Video>[];
    final rawQueue = map['queue'];
    if (rawQueue is List) {
      for (final entry in rawQueue) {
        if (entry is Map) videos.add(Video.fromStoredMap(entry));
      }
    } else if (rawQueue is Map) {
      final keys = rawQueue.keys.toList()
        ..sort((a, b) => _queueKeyOrder(a).compareTo(_queueKeyOrder(b)));
      for (final key in keys) {
        final entry = rawQueue[key];
        if (entry is Map) videos.add(Video.fromStoredMap(entry));
      }
    }

    final creationMillis = map['creationDate'];
    return Playlist(
      id: id,
      name: (map['name'] ?? '').toString(),
      user: (map['user'] ?? '').toString(),
      queue: videos,
      nextId: _asInt(map['nextId']),
      nextSong: _asInt(map['nextSong']),
      creationDate: creationMillis is num
          ? DateTime.fromMillisecondsSinceEpoch(creationMillis.toInt())
          : null,
    );
  }

  static int _queueKeyOrder(Object? key) =>
      int.tryParse(key.toString()) ?? 1 << 30;

  static int _asInt(Object? value) =>
      value is num ? value.toInt() : int.tryParse('${value ?? ''}') ?? 0;

  /// The map written back to `Playlists/<id>` (same 2020 field names).
  Map<String, dynamic> toDatabaseMap() => <String, dynamic>{
    'name': name,
    'user': user,
    'nextId': nextId,
    'nextSong': nextSong,
    'creationDate': getCreationDate(),
    'queue': queue.map((video) => video.toMap()).toList(),
  };
}
