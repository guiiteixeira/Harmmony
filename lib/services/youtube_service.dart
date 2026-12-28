import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/video.dart';

/// YouTube Data API v3 search.
///
/// The API key is **not** in the source anymore (the 2020 code hardcoded
/// one — that key should be restricted/rotated in Google Cloud, it
/// remains in git history). Pass it at run/build time:
///
///     flutter run --dart-define=YOUTUBE_API_KEY=<your-key>
///
/// Without a key, search throws a [YoutubeServiceException] with a clear
/// message instead of failing obscurely. Demo mode does not need a key:
/// it searches a seeded catalog.
class YoutubeService {
  YoutubeService({String? apiKey, http.Client? client})
    : apiKey = apiKey ?? const String.fromEnvironment('YOUTUBE_API_KEY'),
      _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  static const String _baseUrl = 'www.googleapis.com';

  bool get hasApiKey => apiKey.isNotEmpty;

  static const String missingKeyMessage =
      'Chave da YouTube API não configurada. Rode o app com '
      '--dart-define=YOUTUBE_API_KEY=<sua-chave> ou use o modo demo.';

  Future<List<Video>> fetchVideosFromSearch(String searchString) async {
    if (!hasApiKey) {
      throw const YoutubeServiceException(missingKeyMessage);
    }
    final uri = Uri.https(_baseUrl, '/youtube/v3/search', <String, String>{
      'part': 'snippet',
      'q': searchString,
      'maxResults': '10',
      'key': apiKey,
      'type': 'video',
    });
    final response = await _client.get(
      uri,
      headers: const {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      return parseSearchResponse(response.body);
    }
    throw YoutubeServiceException(_errorMessage(response.body));
  }

  /// Fetches one video by id (the 2020 version of this method queried the
  /// wrong endpoint; this uses `/youtube/v3/videos`).
  Future<Video?> fetchVideoById({required String videoId}) async {
    if (!hasApiKey) {
      throw const YoutubeServiceException(missingKeyMessage);
    }
    final uri = Uri.https(_baseUrl, '/youtube/v3/videos', <String, String>{
      'part': 'snippet',
      'id': videoId,
      'key': apiKey,
    });
    final response = await _client.get(
      uri,
      headers: const {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final videos = parseSearchResponse(response.body);
      return videos.isEmpty ? null : videos.first;
    }
    throw YoutubeServiceException(_errorMessage(response.body));
  }

  /// Parses a YouTube Data API list response body into videos, skipping
  /// items without a usable video id.
  static List<Video> parseSearchResponse(String body) {
    final data = jsonDecode(body);
    if (data is! Map) return const <Video>[];
    final items = data['items'];
    if (items is! List) return const <Video>[];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Video.fromMap)
        .where((video) => video.id.isNotEmpty)
        .toList();
  }

  static String _errorMessage(String body) {
    try {
      final data = jsonDecode(body);
      final message = (data as Map)['error']['message'];
      if (message is String && message.isNotEmpty) return message;
    } catch (_) {
      // Fall through to the generic message below.
    }
    return 'Não foi possível buscar no YouTube. Tente novamente mais tarde.';
  }
}

class YoutubeServiceException implements Exception {
  const YoutubeServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}
