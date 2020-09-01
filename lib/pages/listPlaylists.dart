import 'package:Harmmony/models/video.dart';
import 'package:Harmmony/pages/home.dart';
import 'package:Harmmony/pages/video_screen.dart';
import 'package:Harmmony/resources/config.dart';
import 'package:Harmmony/models/playlist.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:Harmmony/resources/colors.dart';
import 'dart:convert';

import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:flutter/services.dart';
import 'package:rflutter_alert/rflutter_alert.dart';

class ListPlaylists extends StatefulWidget {
  ListPlaylists({this.title, this.user});

  final String title;
  final String user;

  @override
  _ListPlaylistsState createState() => _ListPlaylistsState();
}

class _ListPlaylistsState extends State<ListPlaylists> {
  List<Playlist> playlists = [];
  Color lprimary;
  Color lsecondary;
  double fontP;
  double fontT;
  double fontST;

  Future<void> _showPlaylistDialog() async {
    TextEditingController name = TextEditingController();

    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Crie um nome para sua playlist'),
          content: StatefulBuilder(
            builder: (context, setStateAlert) {
              return SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Container(
                      width: 100,
                      child: TextField(
                        controller: name,
                        decoration:
                            InputDecoration(hintText: "Nome da playlist"),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: <Widget>[
            FlatButton(
              child: Text('Cancelar'),
              onPressed: () {
                Navigator.pop(context);
              },
            ),
            FlatButton(
              child: Text('Confirmar'),
              onPressed: () async {
                createPlaylist(name.text);
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  void createPlaylist(String name) async {
    Playlist playlist = Playlist(name: name, user: widget.user, queue: []);

    FirebaseDatabase.instance.reference().child("Playlists").push().set({
      'name': name,
      'user': playlist.user,
      'nextId': 0,
      'nextSong': 0,
      'creationDate': playlist.getCreationDate()
    });

    getPlaylists();
  }

  void showPlaylistCode(Playlist playlist) {
    Alert(
        context: context,
        title: playlist.getName(),
        type: AlertType.info,
        desc: "Este é o código da sua playlist: " + playlist.getId(),
        buttons: [
          DialogButton(
            color: primary,
            child: Text(
              "Copiar",
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: playlist.getId()));
              Navigator.pop(context);
            },
          )
        ]).show();
  }

  void initPreferences() async {
    final vprimary = await Config.instance().getPrimary();
    final vsecondary = await Config.instance().getSecondary();
    final vfontP = await Config.instance().getPFont();
    final vfontT = await Config.instance().getTFont();
    final vfontST = await Config.instance().getSTFont();

    setState(() {
      lprimary = vprimary;
      lsecondary = vsecondary;
      fontP = vfontP;
      fontT = vfontT;
      fontST = vfontST;
    });
  }

  void getPlaylists() {
    FirebaseDatabase.instance
        .reference()
        .child("Playlists")
        .orderByChild("user")
        .equalTo(widget.user)
        .once()
        .then((result) {
      Map<dynamic, dynamic> values = result.value;
      List<Playlist> playlistsAux = [];
      values.forEach((key, value) {
        List<dynamic> fila = value['queue'];
        List<Video> videos = [];
        if (fila != null) {
          fila.forEach((videoMap) {
            Video video = Video(
                id: videoMap['id'],
                thumbnailUrl: videoMap['thumbnailUrl'],
                title: videoMap['title']);
            videos.add(video);
          });
        }

        Playlist playlist = Playlist(
            id: key,
            name: value['name'],
            queue: videos,
            user: value['user'],
            nextSong: value['nextSong'],
            nextId: value['nextId']);
        playlist.setCreationDate(value['creationDate']);
        playlistsAux.add(playlist);
      });

      setState(() {
        playlists = playlistsAux;
      });
    });
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIOverlays(SystemUiOverlay.values);

    getPlaylists();
    initPreferences();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    return WillPopScope(
      child: Scaffold(
        appBar: PreferredSize(
            child: AppBar(
              title: Center(
                  child: Text(
                widget.title,
                style: TextStyle(fontWeight: FontWeight.bold),
              )),
              leading: IconButton(
                  icon: FaIcon(FontAwesomeIcons.arrowLeft),
                  onPressed: () {
                    Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                            builder: (context) => MyHomePage(
                                  title: widget.title,
                                  user: widget.user,
                                )));
                  }),
            ),
            preferredSize: Size.fromHeight(50)),
        body: SingleChildScrollView(
          child: Container(
            child: Column(
              children: [
                [
                  Container(
                      margin: EdgeInsets.only(
                          left: 16, right: 16, top: 40, bottom: 20),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Minhas Playlists",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: fontST,
                            color: lsecondary),
                      ))
                ],
                playlists
                    .map((playlist) => InkWell(
                          child: Card(
                            margin: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Container(
                              width: screenWidth * 0.9,
                              margin: EdgeInsets.all(8),
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  Container(
                                    margin: EdgeInsets.only(
                                        top: 8, bottom: 8, left: 8, right: 16),
                                    child: FaIcon(
                                      FontAwesomeIcons.music,
                                      color: Colors.grey.shade400,
                                    ),
                                  ),
                                  Column(
                                    children: <Widget>[
                                      Container(
                                        width: screenWidth * 0.5,
                                        child: Text(
                                          playlist.getName(),
                                          style: TextStyle(
                                            fontSize: fontP,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: screenWidth * 0.5,
                                        child: Text(
                                          playlist.getCreationDateString(),
                                          style: TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.max,
                                    children: [
                                      Container(
                                        constraints: BoxConstraints(
                                            minWidth: screenWidth * 0.21),
                                        alignment: Alignment.centerRight,
                                        margin: EdgeInsets.only(
                                            top: 8,
                                            bottom: 8,
                                            left: 8,
                                            right: 8),
                                        child: InkWell(
                                          child: FaIcon(
                                            FontAwesomeIcons.eye,
                                            color: Colors.grey.shade400,
                                            size: 16,
                                          ),
                                          onTap: () {
                                            showPlaylistCode(playlist);
                                          },
                                        ),
                                      )
                                    ],
                                  )
                                ],
                              ),
                            ),
                          ),
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      VideoScreen(playlist: playlist),
                                ));
                          },
                        ))
                    .toList()
              ].expand((element) => element).toList(),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          child: FaIcon(
            FontAwesomeIcons.plus,
            size: fontP,
          ),
          onPressed: () {
            _showPlaylistDialog();
          },
        ),
      ),
      onWillPop: () {
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    MyHomePage(title: widget.title, user: widget.user)));
        return new Future(() {
          return false;
        });
      },
    );
  }
}
