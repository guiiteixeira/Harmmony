import 'dart:developer';
import 'dart:io';

import 'package:Harmmony/auth/auth.dart';
import 'package:Harmmony/models/case.dart';
import 'package:Harmmony/models/ong.dart';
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
  List<Case> cases = [];
  List<Video> videos = [];
  Color lprimary;
  Color lsecondary;
  double fontP;
  double fontT;
  double fontST;

  void likeAction(Case casee) async {
    final result = await Firestore.instance
        .collection("user_case_relation")
        .where("case", isEqualTo: casee.id)
        .where("user", isEqualTo: widget.user)
        .limit(1)
        .getDocuments();

    if (result.documents.length > 0) {
      final document = result.documents[0].data;
      Firestore.instance
          .collection("user_case_relation")
          .document(result.documents[0].documentID)
          .updateData({
        'case': document['case'],
        'lastAccessed': document['lastAccessed'],
        'liked': !document['liked'],
        'user': document['user']
      });
    } else {
      Firestore.instance.collection("user_case_relation").add({
        'case': casee.id,
        'lastAccessed': null,
        'liked': true,
        'user': widget.user
      });
    }

    setState(() {
      int index = cases.indexOf(casee);
      cases[index].setLiked(!cases[index].isLiked());
    });
  }

  IconData getLikeIcon(bool liked) {
    if (liked)
      return FontAwesomeIcons.solidHeart;
    else
      return FontAwesomeIcons.heart;
  }


  void _loadVideos(String searchString) async  {
    List<Video> videosLoaded =  await YoutubeService.instance.fetchVideosFromSearch(searchString);
    setState(() {
      videos = videosLoaded;
    });
  }

  Future<Ong> getOng(String ongId) async {
    final documentOngSnapshot =
        await Firestore.instance.collection('ongs').document(ongId).get();

    final documentOng = documentOngSnapshot.data;
    Ong ong = Ong(
        city: documentOng["city"],
        email: documentOng["email"],
        id: documentOngSnapshot.documentID,
        name: documentOng["name"],
        state: documentOng["state"],
        whatsapp: documentOng["whatsapp"]);

    return ong;
  }

  void getAllCases() {
    Firestore.instance
        .collection('cases')
        .snapshots()
        .listen((casesSnapshot) async {
      List<DocumentSnapshot> documentSnapshots = casesSnapshot.documents;
      List<Case> casesAux = [];
      for (final documentCaseSnapshot in documentSnapshots) {
        final documentCase = documentCaseSnapshot.data;
        Ong ong = await getOng(documentCase["ong"]);

        Case casee = Case(
            description: documentCase["description"],
            id: documentCaseSnapshot.documentID,
            ong: ong,
            title: documentCase["title"],
            value: documentCase["valor"].toDouble());

        casesAux.add(casee);
      }

      casesAux = await getLikes(casesAux);

      setState(() {
        cases = casesAux;
      });
    });
  }

  Future<List<Case>> getLikes(List<Case> casesAux) async {
    for (Case casee in casesAux) {
      final result = await Firestore.instance
          .collection("user_case_relation")
          .where("case", isEqualTo: casee.id)
          .where("user", isEqualTo: widget.user)
          .limit(1)
          .getDocuments();

      if (result.documents.length > 0) {
        final document = result.documents[0].data;
        casee.setLiked(document["liked"]);

        final timestamp = document["lastAccessed"];
        if (timestamp != null) {
          casee.setLastAccessed(timestamp.toDate());
        }
      } else {
        casee.setLiked(false);
        casee.setLastAccessed(null);
      }
    }

    return casesAux;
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
                                        margin: EdgeInsets.only(
                                            top: 24, left: 20),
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
                                        )
                                      ),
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
