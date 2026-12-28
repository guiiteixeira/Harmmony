/// A YouTube video in a playlist queue.
///
/// Field names (`id`, `title`, `thumbnailUrl`) are preserved from the 2020
/// Realtime Database schema.
class Video {
  const Video({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
  });

  final String id;
  final String title;
  final String thumbnailUrl;

  /// Parses one item of a YouTube Data API search/videos response.
  ///
  /// Tolerates the shapes the API actually returns: `id` as a map with
  /// `videoId` (search) or as a plain string (videos), and thumbnails that
  /// may only carry some sizes.
  factory Video.fromMap(Map<String, dynamic> videoItem) {
    final rawId = videoItem['id'];
    final String id;
    if (rawId is Map) {
      id = (rawId['videoId'] ?? '').toString();
    } else {
      id = (rawId ?? '').toString();
    }

    final snippet = videoItem['snippet'];
    var title = '';
    var thumbnailUrl = '';
    if (snippet is Map) {
      title = (snippet['title'] ?? '').toString();
      final thumbnails = snippet['thumbnails'];
      if (thumbnails is Map) {
        for (final size in const ['high', 'medium', 'default']) {
          final thumb = thumbnails[size];
          if (thumb is Map && thumb['url'] != null) {
            thumbnailUrl = thumb['url'].toString();
            break;
          }
        }
      }
    }
    if (thumbnailUrl.isEmpty && id.isNotEmpty) {
      thumbnailUrl = 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
    }

    return Video(id: id, title: title, thumbnailUrl: thumbnailUrl);
  }

  /// Parses a video stored in a playlist queue (Realtime Database / demo
  /// persistence), where fields are flat.
  factory Video.fromStoredMap(Map<dynamic, dynamic> map) {
    return Video(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      thumbnailUrl: (map['thumbnailUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'title': title,
    'thumbnailUrl': thumbnailUrl,
  };

  @override
  bool operator ==(Object other) =>
      other is Video &&
      other.id == id &&
      other.title == title &&
      other.thumbnailUrl == thumbnailUrl;

  @override
  int get hashCode => Object.hash(id, title, thumbnailUrl);

  @override
  String toString() => 'Video($id, $title)';
}
