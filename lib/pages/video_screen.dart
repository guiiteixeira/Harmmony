import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../models/playlist.dart';
import '../services/app_mode.dart';
import '../services/app_services.dart';

class VideoScreen extends StatefulWidget {
  const VideoScreen({
    super.key,
    required this.services,
    required this.user,
    required this.playlist,
  });

  final AppServices services;
  final AppUser user;
  final Playlist playlist;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  YoutubePlayerController? _controller;
  StreamSubscription<YoutubePlayerValue>? _subscription;
  late Playlist playlist;
  bool _advancing = false;

  String getTitle(String title) {
    if (title.length > 44) {
      return '${title.substring(0, 42)}..';
    }
    return title;
  }

  Future<void> _savePlaylist() async {
    try {
      await widget.services.playlistsFor(widget.user).savePlaylist(playlist);
    } catch (_) {
      // Playback continues even if persisting nextSong fails.
    }
  }

  @override
  void initState() {
    super.initState();
    playlist = widget.playlist;
    // 2020 bug (last commit: "erro de id maior que o tamanho da fila"):
    // nextSong was incremented before indexing the queue, so opening a
    // playlist whose nextSong was already the last song — or any
    // one-song playlist — crashed with a RangeError. Now the saved
    // nextSong is normalized and that song plays first.
    final current = playlist.currentVideo;
    if (current == null) return;
    _controller = YoutubePlayerController.fromVideoId(
      videoId: current.id,
      autoPlay: true,
      params: const YoutubePlayerParams(mute: false),
    );
    _subscription = _controller!.stream.listen((value) {
      if (value.playerState == PlayerState.ended) {
        _onEnded();
      }
    });
    _savePlaylist();
  }

  Future<void> _onEnded() async {
    if (_advancing || _controller == null) return;
    _advancing = true;
    final next = playlist.advanceToNextSong();
    if (next != null) {
      _controller!.loadVideoById(videoId: next.id);
      if (mounted) setState(() {});
      await _savePlaylist();
    }
    // Let the ended state clear before accepting another one.
    await Future<void>.delayed(const Duration(seconds: 1));
    _advancing = false;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final current = playlist.currentVideo;

    if (current == null || _controller == null) {
      return Scaffold(
        appBar: AppBar(title: Text(playlist.getName())),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Esta playlist ainda não tem músicas. '
              'Busque uma música na tela inicial e adicione a ela.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    var count = 0;
    return Scaffold(
      appBar: AppBar(title: Text(current.title)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            YoutubePlayer(controller: _controller!),
            ...playlist.queue.map((video) {
              count += 1;
              final isCurrent = count - 1 == playlist.nextSong;
              return Card(
                child: Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: screenWidth * 0.9,
                  child: Row(
                    children: [
                      Container(
                        margin: const EdgeInsets.all(5),
                        child: Text(
                          count.toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isCurrent
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          getTitle(video.title),
                          style: TextStyle(
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
