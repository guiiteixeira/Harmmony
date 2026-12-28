import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../models/playlist.dart';
import '../resources/colors.dart';
import '../resources/config.dart';
import '../services/app_mode.dart';
import '../services/app_services.dart';
import '../widgets/app_alert.dart';
import 'home.dart';
import 'video_screen.dart';

class ListPlaylists extends StatefulWidget {
  const ListPlaylists({
    super.key,
    required this.title,
    required this.services,
    required this.user,
  });

  final String title;
  final AppServices services;
  final AppUser user;

  @override
  State<ListPlaylists> createState() => _ListPlaylistsState();
}

class _ListPlaylistsState extends State<ListPlaylists> {
  List<Playlist> playlists = <Playlist>[];
  Color lprimary = primary.shade900;
  Color lsecondary = secondary;
  double fontP = 14;
  double fontT = 16;
  double fontST = 22;

  Future<void> _showPlaylistDialog() async {
    final name = TextEditingController();

    await showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Crie um nome para sua playlist'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      hintText: 'Nome da playlist',
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancelar'),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: const Text('Confirmar'),
              onPressed: () async {
                Navigator.pop(dialogContext);
                await _createPlaylist(name.text);
              },
            ),
          ],
        );
      },
    );
    name.dispose();
  }

  Future<void> _createPlaylist(String name) async {
    if (name.trim().isEmpty) return;
    try {
      await widget.services
          .playlistsFor(widget.user)
          .createPlaylist(name.trim(), widget.user.id);
      await _getPlaylists();
    } catch (e) {
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Erro ao criar playlist',
        description: 'Não foi possível criar. Tente novamente mais tarde.',
      );
    }
  }

  Future<void> _showPlaylistCode(Playlist playlist) {
    return showAppAlert(
      context,
      title: playlist.getName(),
      description: 'Este é o código da sua playlist: ${playlist.getId()}',
      buttonText: 'Copiar',
      onButtonPressed: () {
        Clipboard.setData(ClipboardData(text: playlist.getId()));
      },
    );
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

  Future<void> _getPlaylists() async {
    try {
      final loaded = await widget.services
          .playlistsFor(widget.user)
          .getPlaylists(widget.user.id);
      if (!mounted) return;
      setState(() {
        playlists = loaded;
      });
    } catch (e) {
      if (!mounted) return;
      await showAppAlert(
        context,
        title: 'Erro ao carregar playlists',
        description: 'Não foi possível carregar. Tente novamente mais tarde.',
      );
    }
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    _getPlaylists();
    _initPreferences();
  }

  void _backHome() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) => MyHomePage(
          title: widget.title,
          services: widget.services,
          user: widget.user,
        ),
      ),
    );
  }

  Future<void> _openPlaylist(Playlist playlist) async {
    if (playlist.queue.isEmpty) {
      // In 2020 this crashed the player (index into an empty queue).
      await showAppAlert(
        context,
        title: playlist.getName(),
        description:
            'Esta playlist ainda não tem músicas. '
            'Busque uma música na tela inicial e adicione a ela.',
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => VideoScreen(
          services: widget.services,
          user: widget.user,
          playlist: playlist,
        ),
      ),
    );
    await _getPlaylists();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _backHome();
      },
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: AppBar(
            title: Center(
              child: Text(
                widget.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            leading: IconButton(
              icon: const FaIcon(FontAwesomeIcons.arrowLeft),
              onPressed: _backHome,
            ),
          ),
        ),
        body: Column(
          children: [
            if (widget.user.isDemo) const DemoBanner(),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(
                        left: 16,
                        right: 16,
                        top: 40,
                        bottom: 20,
                      ),
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Minhas Playlists',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: fontST,
                          color: lsecondary,
                        ),
                      ),
                    ),
                    ...playlists.map(
                      (playlist) => InkWell(
                        onTap: () => _openPlaylist(playlist),
                        child: Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Container(
                            width: screenWidth * 0.9,
                            margin: const EdgeInsets.all(8),
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(
                                    top: 8,
                                    bottom: 8,
                                    left: 8,
                                    right: 16,
                                  ),
                                  child: FaIcon(
                                    FontAwesomeIcons.music,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    SizedBox(
                                      width: screenWidth * 0.5,
                                      child: Text(
                                        playlist.getName(),
                                        style: TextStyle(
                                          fontSize: fontP,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    SizedBox(
                                      width: screenWidth * 0.5,
                                      child: Text(
                                        playlist.getCreationDateString(),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.max,
                                  children: [
                                    Container(
                                      constraints: BoxConstraints(
                                        minWidth: screenWidth * 0.21,
                                      ),
                                      alignment: Alignment.centerRight,
                                      margin: const EdgeInsets.all(8),
                                      child: InkWell(
                                        child: FaIcon(
                                          FontAwesomeIcons.eye,
                                          color: Colors.grey.shade400,
                                          size: 16,
                                        ),
                                        onTap: () =>
                                            _showPlaylistCode(playlist),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showPlaylistDialog,
          child: FaIcon(FontAwesomeIcons.plus, size: fontP),
        ),
      ),
    );
  }
}
