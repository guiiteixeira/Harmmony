import 'package:Harmmony/models/playlist.dart';
import 'package:Harmmony/models/video.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class VideoScreen extends StatefulWidget {
  final Playlist playlist;

  VideoScreen({this.playlist});

  @override
  _VideoScreenState createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  YoutubePlayerController _controller;

  Playlist playlist;

  String getTitle(String title) {
    if (title.length > 44) {
      return title.substring(0, 42) + "..";
    } else
      return title;
  }

  void salvarPlaylist(Playlist playlist) {
    List<dynamic> fila = [];

    for (int i = 0; i < playlist.queue.length; i++) {
      Video value = playlist.queue.elementAt(i);
      fila.add({
        "id": value.id,
        "thumbnailUrl": value.thumbnailUrl,
        "title": value.title
      });
    }

    FirebaseDatabase.instance
        .reference()
        .child("Playlists")
        .child(playlist.id)
        .set({
      'name': playlist.name,
      'user': playlist.user,
      'nextId': playlist.nextId,
      'nextSong': playlist.nextSong,
      'creationDate': playlist.getCreationDate(),
      'queue': fila
    });
  }

  @override
  void initState() {
    super.initState();
    playlist = widget.playlist;
    playlist.nextSong = playlist.nextSong + 1;
    salvarPlaylist(playlist);
    _controller = YoutubePlayerController(
      initialVideoId: playlist.queue.elementAt(playlist.nextSong).id,
      flags: YoutubePlayerFlags(
        mute: false,
        autoPlay: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    int count = 0;
    return Scaffold(
        appBar: AppBar(
          title: Text(playlist.queue.elementAt(playlist.nextSong).title),
        ),
        body: Column(
            children: [
          [
            YoutubePlayer(
              controller: _controller,
              showVideoProgressIndicator: true,
              onReady: () {
                print('Player is ready.');
              },
              onEnded: (_) {
                setState(() {
                  _controller
                      .load(playlist.queue.elementAt(playlist.nextSong).id);
                  if ((playlist.nextSong + 1) >= playlist.queue.length) {
                    playlist.nextSong = 0;
                  } else {
                    playlist.nextSong = playlist.nextSong + 1;
                  }
                  salvarPlaylist(playlist);
                });
              },
            ),
          ],
          playlist.queue.map((Video video) {
            count += 1;

            return Card(
              child: Container(
                margin: EdgeInsets.only(top: 10),
                width: screenWidth * 0.9,
                child: Row(
                  children: [
                    Container(
                      margin: EdgeInsets.all(5),
                      child: Text(
                        count.toString(),
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    Container(
                      child: Text(getTitle(video.title)),
                    ),
                  ],
                ),
              ),
            );
          }).toList()
        ].expand((element) => element).toList()));
  }
}
