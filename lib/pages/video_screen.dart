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
      'nextId': playlist.nextId + 1,
      'nextSong': playlist.nextSong,
      'creationDate': playlist.getCreationDate(),
      'queue': fila
    });
  }

  @override
  void initState() {
    super.initState();
    playlist = widget.playlist;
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
    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.queue.elementAt(playlist.nextSong).title),
      ),
      body: YoutubePlayer(
        controller: _controller,
        showVideoProgressIndicator: true,
        onReady: () {
          print('Player is ready.');
        },
        onEnded: (_) {
          setState(() {
            _controller.load(playlist.queue.elementAt(playlist.nextSong).id);
            if ((playlist.nextSong + 1) == playlist.queue.length) {
              playlist.nextSong = 0;
            } else {
              playlist.nextSong = playlist.nextSong + 1;
            }
            salvarPlaylist(playlist);
          });
        },
      ),
    );
  }
}
