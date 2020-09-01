import 'dart:developer';
import 'dart:io';

import 'package:Harmmony/auth/auth.dart';
import 'package:Harmmony/models/playlist.dart';
import 'package:Harmmony/pages/listPlaylists.dart';
import 'package:Harmmony/pages/login.dart';
import 'package:Harmmony/pages/settings.dart';
import 'package:Harmmony/resources/colors.dart';
import 'package:Harmmony/resources/config.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:Harmmony/models/video.dart';
import 'package:Harmmony/services/youtube_service.dart';

class MyHomePage extends StatefulWidget {
  MyHomePage({Key key, this.title, this.user}) : super(key: key);

  final String title;
  final String user;

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Video> videos = [];
  Color lprimary;
  Color lsecondary;
  double fontP;
  double fontT;
  double fontST;
  String playlistId;
  List<Playlist> playlists = [];

  void _loadVideos(String searchString) async {
    List<Video> videosLoaded =
        await YoutubeService.instance.fetchVideosFromSearch(searchString);
    setState(() {
      videos = videosLoaded;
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
            id: key, name: value['name'], queue: videos, user: value['user']);
        playlist.setCreationDate(value['creationDate']);
        playlistsAux.add(playlist);
      });

      setState(() {
        playlists = playlistsAux;
      });
    });
  }

  Future<void> _addVideoDialog(Video video) async {
    TextEditingController controller = TextEditingController();
    double opacityIdPlaylist = 0;

    return showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Adicionar música à playlist'),
          content: StatefulBuilder(
            builder: (context, setStateAlert) {
              return SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    Container(
                      width: 100,
                      child: Column(children: [
                        DropdownButton(
                          hint: Text("Selecionar"),
                          items: [
                            playlists
                                .map(
                                  (playlist) => DropdownMenuItem(
                                    child: Container(
                                        child: Text(playlist.getName()),
                                        width: 200),
                                    value: playlist.getId(),
                                  ),
                                )
                                .toList(),
                            [
                              DropdownMenuItem(
                                child: Container(
                                    child: Text("Digitar ID Playlist"),
                                    width: 200),
                                value: "other",
                              )
                            ]
                          ].expand((x) => x).toList(),
                          onChanged: (newValue) async {
                            setStateAlert(() {
                              playlistId = newValue;
                              newValue == "other"
                                  ? opacityIdPlaylist = 1
                                  : opacityIdPlaylist = 0;
                            });
                          },
                          value: playlistId,
                        ),
                        Opacity(
                          opacity: opacityIdPlaylist,
                          child: TextField(
                            controller: controller,
                            decoration:
                                InputDecoration(hintText: "ID da Playlist"),
                          ),
                        )
                      ]),
                    )
                  ],
                ),
              );
            },
          ),
          actions: <Widget>[
            FlatButton(
              child: Text('Confirmar'),
              onPressed: () async {
                if (playlistId == "other") {
                  addToPlaylist(controller.text, video);
                } else {
                  addToPlaylist(playlistId, video);
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void addToPlaylist(String idPlaylist, Video video) {
    FirebaseDatabase.instance
        .reference()
        .child("Playlists")
        .child(idPlaylist)
        .once()
        .then((result) {
      Map<dynamic, dynamic> value = result.value;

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
          id: idPlaylist,
          name: value['name'],
          queue: videos,
          user: value['user'],
          nextId: value['nextId'],
          nextSong: value['nextSong']);
      playlist.setCreationDate(value['creationDate']);

      if (fila == null) {
        criarFila(playlist, video);
      } else {
        adicionarNaFila(playlist, video);
      }
    });
  }

  void criarFila(Playlist playlist, Video video) {
    playlist.queue = [];
    playlist.queue.add(video);

    salvarPlaylist(playlist);
  }

  void adicionarNaFila(Playlist playlist, Video video) {
    playlist.queue.add(video);
    salvarPlaylist(playlist);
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
      'nextId': playlist.nextId + 1,
      'nextSong': playlist.nextSong,
      'creationDate': playlist.getCreationDate(),
      'queue': fila
    });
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

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIOverlays(SystemUiOverlay.values);

    initPreferences();
    getPlaylists();
  }

  @override
  Widget build(BuildContext context) {
    double buttonWidth = MediaQuery.of(context).size.width / 4;
    double screenWidth = MediaQuery.of(context).size.width;
    final searchString = TextEditingController();

    return Scaffold(
        appBar: PreferredSize(
            child: AppBar(
              title: Center(
                  child: Text(
                widget.title,
                style: TextStyle(fontWeight: FontWeight.bold),
              )),
            ),
            preferredSize: Size.fromHeight(50)),
        body: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                  child: Container(
                child: Column(
                  children: [
                    [
                      Container(
                        margin: EdgeInsets.only(
                            left: 16, right: 16, top: 20, bottom: 20),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Bem Vindo ao Harmmony!",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: fontST,
                              color: lsecondary),
                        ),
                      ),
                      Container(
                        margin:
                            EdgeInsets.only(left: 16, right: 16, bottom: 10),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Busque uma música e clique sobre ela para adicionar a uma playlist",
                          style: TextStyle(
                              color: Colors.grey.shade700, fontSize: fontP),
                        ),
                      ),
                      Row(
                        children: <Widget>[
                          Container(
                            width: screenWidth * 0.8,
                            margin: EdgeInsets.only(left: 15),
                            child: TextField(
                              controller: searchString,
                              decoration:
                                  InputDecoration(hintText: "Buscar música"),
                            ),
                          ),
                          Container(
                            width: 50,
                            margin: EdgeInsets.only(top: 5, bottom: 10),
                            child: Container(
                                width: buttonWidth,
                                child: IconButton(
                                  icon: FaIcon(
                                    FontAwesomeIcons.search,
                                    color: primary.shade900,
                                  ),
                                  onPressed: () {
                                    FocusScope.of(context).unfocus();
                                    _loadVideos(searchString.text);
                                  },
                                )),
                          )
                        ],
                      ),
                    ],
                    videos
                        .map((video) => Card(
                            margin: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 10),
                            child: InkWell(
                              onTap: () => _addVideoDialog(video),
                              child: Row(
                                children: <Widget>[
                                  Container(
                                    margin: EdgeInsets.only(
                                        top: 15, left: 20, bottom: 15),
                                    alignment: Alignment.centerLeft,
                                    child: Image(
                                      width: 150.0,
                                      image: NetworkImage(video.thumbnailUrl),
                                    ),
                                  ),
                                  Container(
                                      margin: EdgeInsets.only(top: 8, left: 20),
                                      alignment: Alignment.centerLeft,
                                      width: 150,
                                      child: Text(
                                        video.title,
                                        style: TextStyle(fontSize: fontP),
                                      )),
                                ],
                              ),
                            )))
                        .toList()
                  ].expand((element) => element).toList(),
                ),
              )),
            ),
            Container(
                height: 50,
                color: primary,
                child: Row(
                  children: <Widget>[
                    Container(
                        width: buttonWidth,
                        child: IconButton(
                            color: Colors.white,
                            icon: FaIcon(
                              FontAwesomeIcons.powerOff,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              exit(1);
                            })),
                    Container(
                        width: buttonWidth,
                        child: IconButton(
                          color: Colors.white,
                          icon: FaIcon(
                            FontAwesomeIcons.signOutAlt,
                            color: Colors.white,
                          ),
                          onPressed: () {
                            Auth().signOut();
                            Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Login(),
                                ));
                          },
                        )),
                    Container(
                        width: buttonWidth,
                        child: IconButton(
                            icon: FaIcon(
                              FontAwesomeIcons.solidHeart,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ListPlaylists(
                                      title: widget.title,
                                      user: widget.user,
                                    ),
                                  ));
                            })),
                    Container(
                        width: buttonWidth,
                        child: IconButton(
                            color: Colors.white,
                            icon: FaIcon(
                              FontAwesomeIcons.wrench,
                              color: Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => Settings(
                                      title: widget.title,
                                      user: widget.user,
                                    ),
                                  ));
                            })),
                  ],
                ))
          ],
        ));
  }
}
