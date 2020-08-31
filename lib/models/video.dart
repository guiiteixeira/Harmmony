class Video {
  final String id;
  final String title;
  final String thumbnailUrl;

  Video({
    this.id,
    this.title,
    this.thumbnailUrl,
  });

  factory Video.fromMap(Map<String, dynamic> videoItem) {
    return Video(
      id: videoItem['id']['videoId'],
      title: videoItem['snippet']['title'],
      thumbnailUrl: videoItem['snippet']['thumbnails']['high']['url'],
    );
  }
}