import 'dart:convert';
import 'dart:io';
import 'package:Harmmony/models/video.dart';
import 'package:http/http.dart' as http;

class YoutubeService {
  YoutubeService._instantiate();

  static final YoutubeService instance = YoutubeService._instantiate();

  final String _baseUrl = 'www.googleapis.com';
  final String API_KEY = 'AIzaSyBXgIgfWEH63aclDeBBITCdW-vaeYuMMAo';

  Future<List<Video>> fetchVideosFromSearch(String searchString) async {
    Map<String, String> parameters = {
      'part': 'snippet',
      'q': searchString,
      'maxResults': '10',
      'key': API_KEY,
      'type': 'video',
    };
    Uri uri = Uri.https(
      _baseUrl,
      '/youtube/v3/search',
      parameters,
    );
    Map<String, String> headers = {
      HttpHeaders.contentTypeHeader: 'application/json',
    };

    var response = await http.get(uri, headers: headers);
    if (response.statusCode == 200) {
      var data = json.decode(response.body);

      List<dynamic> videosJson = data['items'];

      List<Video> videos = [];
      videosJson.forEach(
        (json) => videos.add(
          Video.fromMap(json),
        ),
      );
      return videos;
    } else {
      throw json.decode(response.body)['error']['message'];
    }
  }

  Future<Video> fetchVideoById({String videoId}) async {
    Map<String, String> parameters = {
      'part': 'snippet',
      'type': 'video',
      'relatedToVideoId': videoId,
      'key': API_KEY,
    };
    Uri uri = Uri.https(
      _baseUrl,
      '/youtube/v3/playlistItems',
      parameters,
    );
    Map<String, String> headers = {
      HttpHeaders.contentTypeHeader: 'application/json',
    };

    // Get Playlist Videos
    var response = await http.get(uri, headers: headers);
    if (response.statusCode == 200) {
      var data = json.decode(response.body);

      List<dynamic> videosJson = data['items'];

      // Fetch first eight videos from uploads playlist
      Video video;
      videosJson.forEach(
        (json) => video = Video.fromMap(json['snippet']),
      );
      return video;
    } else {
      throw json.decode(response.body)['error']['message'];
    }
  }
}
