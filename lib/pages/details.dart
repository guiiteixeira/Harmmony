import 'package:Harmmony/models/playlist.dart';
import 'package:Harmmony/models/video.dart';
import 'package:Harmmony/pages/video_screen.dart';
import 'package:Harmmony/services/youtube_service.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class Details extends StatefulWidget {
  Details({this.id});

  final String id;

  @override
  _DetailsState createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  Playlist _playlist;
  List<Video> loadedVideos;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initPlaylist();
  }

  _initPlaylist() async {
    FirebaseDatabase.instance
        .reference()
        .child("Playlists")
        .child(widget.id)
        .once()
        .then((result) {
      Map<dynamic, dynamic> values = result.value;
      Playlist playlist;
      values.forEach((key, value) {
        playlist = Playlist(
            id: key,
            name: value['name'],
            queue: value['queue'],
            user: value['user']);
      });

      setState(() {
        _playlist = playlist;
      });
    });
  }

  _buildVideo(Video video) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoScreen(id: video.id),
        ),
      ),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 20.0, vertical: 5.0),
        padding: EdgeInsets.all(10.0),
        height: 140.0,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, 1),
              blurRadius: 6.0,
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Image(
              width: 150.0,
              image: NetworkImage(video.thumbnailUrl),
            ),
            SizedBox(width: 10.0),
            Expanded(
              child: Text(
                video.title,
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _loadMoreVideos(int index) async {
    _isLoading = true;
    Video moreVideo = await YoutubeService.instance
        .fetchVideoById(videoId: _playlist.queue.elementAt(index).id);
    setState(() {
      loadedVideos.add(moreVideo);
    });
    _isLoading = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('YouTube Channel'),
      ),
      body: _playlist != null
          ? NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollDetails) {
                var loadedVideos;
                if (!_isLoading &&
                    _playlist.queue.length != int.parse(loadedVideos.length) &&
                    scrollDetails.metrics.pixels ==
                        scrollDetails.metrics.maxScrollExtent) {
                  _loadMoreVideos(loadedVideos.length - 1);
                }
                return false;
              },
              child: ListView.builder(
                itemCount: 1 + _playlist.queue.length,
                itemBuilder: (BuildContext context, int index) {
                  Video video = loadedVideos[index - 1];
                  return _buildVideo(video);
                },
              ),
            )
          : Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor, // Red
                ),
              ),
            ),
    );
  }
}
