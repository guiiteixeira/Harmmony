import 'dart:developer';
import 'dart:io';

import 'package:Harmmony/auth/auth.dart';
import 'package:Harmmony/pages/details.dart';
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

  void _loadVideos(String searchString) async {
    List<Video> videosLoaded =
        await YoutubeService.instance.fetchVideosFromSearch(searchString);
    setState(() {
      videos = videosLoaded;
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

    // getAllCases();

    initPreferences();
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
                            EdgeInsets.only(left: 16, right: 16, bottom: 20),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "Busque uma música e clique sobre ela para adicionar a uma playlist",
                          style: TextStyle(
                              color: Colors.grey.shade700, fontSize: fontP),
                        ),
                      ),
                      Container(
                        width: screenWidth,
                        margin: EdgeInsets.only(top: 20),
                        child: Text("Buscar Video",
                            style: TextStyle(
                                color: secondary, fontWeight: FontWeight.bold)),
                      ),
                      Row(
                        children: <Widget>[
                          Container(
                            width: 50,
                            child: TextField(
                              controller: searchString,
                              decoration: InputDecoration(
                                  // border: InputBorder.none,
                                  hintText: "Digite aqui o nome do video"),
                            ),
                          ),
                          Container(
                            width: 50,
                            margin: EdgeInsets.only(top: 40, bottom: 40),
                            child: RaisedButton(
                              child: Text("Enviar",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  )),
                              onPressed: () {
                                _loadVideos(searchString.text);
                              },
                              color: primary.shade900,
                            ),
                          )
                        ],
                      ),
                    ],
                    videos
                        .map((video) => Card(
                              margin: EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              child: Row(
                                children: <Widget>[
                                  // Column(
                                  //   children: <Widget>[
                                  Container(
                                    // width: screenWidth * 0.7,
                                    margin: EdgeInsets.only(top: 24, left: 20),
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
                                  //   ],
                                  // ),
                                ],
                              ),
                            ))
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
