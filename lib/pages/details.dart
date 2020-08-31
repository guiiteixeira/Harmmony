import 'package:Harmmony/models/playlist.dart';
import 'package:Harmmony/models/video.dart';
import 'package:Harmmony/pages/video_screen.dart';
import 'package:flutter/material.dart';

class Details extends StatefulWidget {
  Details({this.playlist});

  final Playlist playlist;

  @override
  _DetailsState createState() => _DetailsState();
}

class _DetailsState extends State<Details> {
  _buildVideo(Video video) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoScreen(video: video),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.playlist.name),
      ),
      body: widget.playlist != null
          ? ListView.builder(
              itemCount: widget.playlist.queue.length,
              itemBuilder: (BuildContext context, int index) {
                Video video = widget.playlist.queue.elementAt(index);
                return _buildVideo(video);
              },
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
