import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../models/playlist.dart';
import '../models/video.dart';
import '../resources/colors.dart';
import '../resources/config.dart';
import '../services/app_mode.dart';
import '../services/app_services.dart';
import '../services/demo_services.dart';
import '../services/youtube_service.dart';
import '../widgets/app_alert.dart';
import 'list_playlists.dart';
import 'login.dart';
import 'settings.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({
    super.key,
    required this.title,
    required this.services,
    required this.user,
  });

  final String title;
  final AppServices services;
  final AppUser user;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Video> videos = <Video>[];
  Color lprimary = primary.shade900;
  Color lsecondary = secondary;
  double fontP = 14;
  double fontT = 16;
  double fontST = 22;
  String? playlistId;
  List<Playlist> playlists = <Playlist>[];
  final searchString = TextEditingController();

  @override
  void dispose() {
    searchString.dispose();
    super.dispose();
  }

  Future<void> _loadVideos(String query) async {
    try {
      final List<Video> videosLoaded;
      if (widget.user.isDemo) {
        // Demo search filters the seeded catalog — no API key needed.
        videosLoaded = DemoPlaylistsRepository.searchCatalog(query);
      } else {
        videosLoaded = await widget.services.youtube.fetchVideosFromSearch(
          query,
        );
      }
      if (!mounted) return;
      setState(() {
        videos = videosLoaded;
      });
      if (videosLoaded.isEmpty) {
        await showAppAlert(
          context,
          title: 'Nenhuma música encontrada',
          description: widget.user.isDemo
              ? 'No modo demo a busca cobre só o catálogo de exemplo. '
                    'Busque por exemplo "Queen" ou deixe vazio para ver tudo.'
              : 'Tente outro termo de busca.',
        );
      }
    } on YoutubeServiceException catch (e) {
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Erro na busca',
        description: e.message,
      );
    } catch (e) {
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Erro na busca',
        description: 'Não foi possível buscar. Tente novamente mais tarde.',
      );
    }
  }

  Future<void> _getPlaylists() async {
    try {
      final loaded = await widget.services
          .playlistsFor(widget.user)
          .getPlaylists(widget.user.id);
      if (!mounted) return;
      setState(() {
        playlists = loaded;
      });
    } catch (_) {
      // Keep the screen usable; adding by playlist code still works.
    }
  }

  Future<void> _addVideoDialog(Video video) async {
    final controller = TextEditingController();
    var opacityIdPlaylist = 0.0;
    playlistId = null;

    await showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Adicionar música à playlist'),
          content: StatefulBuilder(
            builder: (context, setStateAlert) {
              return SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    SizedBox(
                      width: 100,
                      child: Column(
                        children: [
                          DropdownButton<String>(
                            hint: const Text('Selecionar'),
                            items: <DropdownMenuItem<String>>[
                              ...playlists.map(
                                (playlist) => DropdownMenuItem<String>(
                                  value: playlist.getId(),
                                  child: SizedBox(
                                    width: 200,
                                    child: Text(playlist.getName()),
                                  ),
                                ),
                              ),
                              const DropdownMenuItem<String>(
                                value: 'other',
                                child: SizedBox(
                                  width: 200,
                                  child: Text('Digitar ID Playlist'),
                                ),
                              ),
                            ],
                            onChanged: (newValue) {
                              setStateAlert(() {
                                playlistId = newValue;
                                opacityIdPlaylist = newValue == 'other' ? 1 : 0;
                              });
                            },
                            value: playlistId,
                          ),
                          Opacity(
                            opacity: opacityIdPlaylist,
                            child: TextField(
                              controller: controller,
                              decoration: const InputDecoration(
                                hintText: 'ID da Playlist',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            TextButton(
              child: const Text('Confirmar'),
              onPressed: () async {
                final targetId = playlistId == 'other'
                    ? controller.text.trim()
                    : playlistId;
                Navigator.of(dialogContext).pop();
                if (targetId == null || targetId.isEmpty) return;
                await _addToPlaylist(targetId, video);
              },
            ),
          ],
        );
      },
    );
    controller.dispose();
  }

  Future<void> _addToPlaylist(String idPlaylist, Video video) async {
    try {
      final added = await widget.services
          .playlistsFor(widget.user)
          .addVideoToPlaylist(idPlaylist, video);
      if (!mounted) return;
      await showAppAlert(
        context,
        title: added ? 'Música adicionada' : 'Playlist não encontrada',
        description: added
            ? '"${video.title}" foi adicionada à playlist.'
            : 'Confira o código da playlist e tente novamente.',
      );
      if (added) await _getPlaylists();
    } catch (e) {
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Erro ao adicionar',
        description: 'Não foi possível adicionar. Tente novamente mais tarde.',
      );
    }
  }

  Future<void> _initPreferences() async {
    final vprimary = await Config.instance().getPrimary();
    final vsecondary = await Config.instance().getSecondary();
    final vfontP = await Config.instance().getPFont();
    final vfontT = await Config.instance().getTFont();
    final vfontST = await Config.instance().getSTFont();
    if (!mounted) return;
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
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    _initPreferences();
    _getPlaylists();
  }

  Future<void> _signOut() async {
    await widget.services.authFor(widget.user).signOut();
    if (!mounted) return;
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => Login(services: widget.services),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buttonWidth = MediaQuery.of(context).size.width / 4;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(50),
        child: AppBar(
          title: Center(
            child: Text(
              widget.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
      body: Column(
        children: <Widget>[
          if (widget.user.isDemo) const DemoBanner(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      top: 20,
                      bottom: 20,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Bem Vindo ao Harmmony!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: fontST,
                        color: lsecondary,
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 10,
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Busque uma música e clique sobre ela para adicionar a uma playlist',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: fontP,
                      ),
                    ),
                  ),
                  Row(
                    children: <Widget>[
                      Container(
                        width: screenWidth * 0.8,
                        margin: const EdgeInsets.only(left: 15),
                        child: TextField(
                          controller: searchString,
                          decoration: const InputDecoration(
                            hintText: 'Buscar música',
                          ),
                          onSubmitted: _loadVideos,
                        ),
                      ),
                      Container(
                        width: 50,
                        margin: const EdgeInsets.only(top: 5, bottom: 10),
                        child: SizedBox(
                          width: buttonWidth,
                          child: IconButton(
                            icon: FaIcon(
                              FontAwesomeIcons.magnifyingGlass,
                              color: primary.shade900,
                            ),
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              _loadVideos(searchString.text);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  ...videos.map(
                    (video) => Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: InkWell(
                        onTap: () => _addVideoDialog(video),
                        child: Row(
                          children: <Widget>[
                            Container(
                              margin: const EdgeInsets.only(
                                top: 15,
                                left: 20,
                                bottom: 15,
                              ),
                              alignment: Alignment.centerLeft,
                              child: Image.network(
                                video.thumbnailUrl,
                                width: 150,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox(
                                      width: 150,
                                      height: 84,
                                      child: Icon(Icons.music_note),
                                    ),
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.only(top: 8, left: 20),
                              alignment: Alignment.centerLeft,
                              width: 150,
                              child: Text(
                                video.title,
                                style: TextStyle(fontSize: fontP),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 50,
            color: primary,
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: buttonWidth,
                  child: IconButton(
                    color: Colors.white,
                    icon: const FaIcon(
                      FontAwesomeIcons.powerOff,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      // 2020 called exit(1); SystemNavigator.pop is the
                      // supported way to leave the app.
                      SystemNavigator.pop();
                    },
                  ),
                ),
                SizedBox(
                  width: buttonWidth,
                  child: IconButton(
                    color: Colors.white,
                    icon: const FaIcon(
                      FontAwesomeIcons.rightFromBracket,
                      color: Colors.white,
                    ),
                    onPressed: _signOut,
                  ),
                ),
                SizedBox(
                  width: buttonWidth,
                  child: IconButton(
                    icon: const FaIcon(
                      FontAwesomeIcons.rectangleList,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<void>(
                          builder: (context) => ListPlaylists(
                            title: widget.title,
                            services: widget.services,
                            user: widget.user,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: buttonWidth,
                  child: IconButton(
                    color: Colors.white,
                    icon: const FaIcon(
                      FontAwesomeIcons.wrench,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute<void>(
                          builder: (context) => Settings(
                            title: widget.title,
                            services: widget.services,
                            user: widget.user,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
