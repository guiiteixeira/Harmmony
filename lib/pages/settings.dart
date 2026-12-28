import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../resources/colors.dart';
import '../resources/config.dart';
import '../services/app_mode.dart';
import '../services/app_services.dart';
import '../widgets/app_alert.dart';
import 'home.dart';
import 'login.dart';

class Settings extends StatefulWidget {
  const Settings({
    super.key,
    required this.title,
    required this.services,
    required this.user,
  });

  final String title;
  final AppServices services;
  final AppUser user;

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  String username = '';
  String fontValue = 'Normal';
  String themeValue = 'Colorido';
  Color lprimary = primary.shade900;
  Color lsecondary = secondary;
  double fontP = 14;
  double fontT = 16;
  double fontST = 22;

  Future<void> _initRealPreferences() async {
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

  Future<void> _showChoiceDialog({
    required String title,
    required List<String> options,
    required String current,
    required String preferenceKey,
    required ValueChanged<String> onChanged,
  }) async {
    var selected = current;
    await showDialog<void>(
      context: context,
      barrierDismissible: false, // user must tap button!
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: StatefulBuilder(
            builder: (context, setStateAlert) {
              return SingleChildScrollView(
                child: ListBody(
                  children: <Widget>[
                    SizedBox(
                      width: 100,
                      child: DropdownButton<String>(
                        hint: const Text('Selecionar'),
                        items: options
                            .map(
                              (option) => DropdownMenuItem<String>(
                                value: option,
                                child: SizedBox(
                                  width: 200,
                                  child: Text(option),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (newValue) async {
                          if (newValue == null) return;
                          setStateAlert(() {
                            selected = newValue;
                          });
                          onChanged(newValue);
                          await (await SharedPreferences.getInstance())
                              .setString(preferenceKey, newValue);
                        },
                        value: selected,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Confirmar'),
              onPressed: () async {
                await _initRealPreferences();
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showFontDialog() => _showChoiceDialog(
    title: 'Escolher tamanho',
    options: const ['Normal', 'Aumentada'],
    current: fontValue,
    preferenceKey: 'font',
    onChanged: (value) => fontValue = value,
  );

  Future<void> _showThemeDialog() => _showChoiceDialog(
    title: 'Escolher tema',
    options: const ['Colorido', 'Dark'],
    current: themeValue,
    preferenceKey: 'theme',
    onChanged: (value) => themeValue = value,
  );

  Future<void> _initPreferences() async {
    final font = await Config.instance().getFontPreference();
    final theme = await Config.instance().getTheme();
    if (!mounted) return;
    setState(() {
      fontValue = font;
      themeValue = theme;
    });
  }

  Future<void> _loadUsername() async {
    final name =
        widget.user.name ??
        await widget.services.authFor(widget.user).getUserName(widget.user.id);
    if (!mounted) return;
    setState(() {
      username = name ?? '';
    });
  }

  @override
  void initState() {
    super.initState();
    _loadUsername();
    _initPreferences();
    _initRealPreferences();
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
          ),
        ),
        body: Column(
          children: [
            if (widget.user.isDemo) const DemoBanner(),
            Expanded(
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: screenWidth * 0.9,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      child: Row(
                        children: [
                          FaIcon(
                            FontAwesomeIcons.user,
                            size: screenWidth * 0.2,
                            color: lsecondary,
                          ),
                          Container(
                            alignment: Alignment.center,
                            width: screenWidth * 0.6,
                            child: Text(
                              username,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: lprimary,
                                fontSize: fontST,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: screenWidth * 0.9,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey.shade400),
                        ),
                      ),
                      child: InkWell(
                        onTap: _showFontDialog,
                        child: Text(
                          'Alterar tamanho da fonte',
                          style: TextStyle(fontSize: fontP),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: screenWidth * 0.9,
                      height: 30,
                      child: InkWell(
                        onTap: _showThemeDialog,
                        child: Center(
                          child: Text(
                            'Alterar tema',
                            style: TextStyle(fontSize: fontP),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: screenWidth * 0.9,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey.shade400),
                        ),
                      ),
                      child: InkWell(
                        onTap: _signOut,
                        child: Text('Sair', style: TextStyle(fontSize: fontP)),
                      ),
                    ),
                    Container(
                      width: 100,
                      height: 30,
                      margin: const EdgeInsets.only(top: 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: lprimary,
                      ),
                      alignment: Alignment.center,
                      child: InkWell(
                        onTap: _backHome,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const FaIcon(
                              FontAwesomeIcons.house,
                              size: 20,
                              color: Colors.white,
                            ),
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              child: Text(
                                'Voltar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: fontP,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
