import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:harmmony/services/youtube_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('YoutubeService', () {
    test('without an API key, search fails with a clear message', () async {
      final service = YoutubeService(apiKey: '');
      expect(service.hasApiKey, isFalse);
      await expectLater(
        service.fetchVideosFromSearch('queen'),
        throwsA(
          isA<YoutubeServiceException>().having(
            (e) => e.message,
            'message',
            contains('YOUTUBE_API_KEY'),
          ),
        ),
      );
    });

    test('search parses the API response and sends the key', () async {
      late Uri requestedUri;
      final client = MockClient((request) async {
        requestedUri = request.url;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'items': <dynamic>[
                <String, dynamic>{
                  'id': <String, dynamic>{'videoId': 'fJ9rUzIMcZQ'},
                  'snippet': <String, dynamic>{
                    'title': 'Queen – Bohemian Rhapsody',
                    'thumbnails': <String, dynamic>{
                      'high': <String, dynamic>{'url': 'https://img/high.jpg'},
                    },
                  },
                },
                // Channel results have no videoId and are skipped.
                <String, dynamic>{
                  'id': <String, dynamic>{'channelId': 'UC123'},
                  'snippet': <String, dynamic>{'title': 'Um canal'},
                },
              ],
            }),
          ),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = YoutubeService(apiKey: 'test-key', client: client);
      final videos = await service.fetchVideosFromSearch('queen');

      expect(videos.length, 1);
      expect(videos.single.id, 'fJ9rUzIMcZQ');
      expect(requestedUri.path, '/youtube/v3/search');
      expect(requestedUri.queryParameters['q'], 'queen');
      expect(requestedUri.queryParameters['key'], 'test-key');
      expect(requestedUri.queryParameters['type'], 'video');
    });

    test('API errors surface the API message', () async {
      final client = MockClient(
        (request) async => http.Response(
          jsonEncode(<String, dynamic>{
            'error': <String, dynamic>{'message': 'quota exceeded'},
          }),
          403,
        ),
      );
      final service = YoutubeService(apiKey: 'test-key', client: client);
      await expectLater(
        service.fetchVideosFromSearch('queen'),
        throwsA(
          isA<YoutubeServiceException>().having(
            (e) => e.message,
            'message',
            'quota exceeded',
          ),
        ),
      );
    });

    test('parseSearchResponse tolerates malformed bodies', () {
      expect(YoutubeService.parseSearchResponse('{}'), isEmpty);
      expect(YoutubeService.parseSearchResponse('[]'), isEmpty);
      expect(YoutubeService.parseSearchResponse('{"items": "nope"}'), isEmpty);
    });
  });
}
