import 'package:Harmmony/models/video.dart';
import 'package:intl/intl.dart';
import 'dart:ffi';

class Playlist {
  String id;
  String name;
  List<Video> queue;
  String user;
  DateTime creationDate;

  Playlist({this.id, this.name, this.queue, this.user}) {
    creationDate = DateTime.now();
  }

  getId() {
    return id;
  }

  getName() {
    return name;
  }

  getQueue() {
    return queue;
  }

  getUser() {
    return user;
  }

  getCreationDateString() {
    DateFormat formatter = DateFormat('dd/MM/yyyy \'às\' HH:mm');
    return formatter.format(creationDate);
  }

  setCreationDate(int millisseconds) {
    creationDate = DateTime.fromMillisecondsSinceEpoch(millisseconds);
  }
}
