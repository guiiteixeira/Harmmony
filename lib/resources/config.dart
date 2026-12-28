import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'colors.dart';

/// Font-size and theme preferences, preserved from 2020 (`font` and
/// `theme` keys in shared_preferences).
class Config {
  final double normalPFont = 14;
  final double normalTFontAumentadaPFont = 16;
  final double normalSTFont = 22;
  final double aumentadaTFont = 18;
  final double aumentadaSTFont = 24;

  static Config? _config;

  static Config instance() => _config ??= Config();

  Future<double> getPFont() async {
    if ((await getFontPreference()) == 'Normal') {
      return normalPFont;
    }
    return normalTFontAumentadaPFont;
  }

  Future<double> getTFont() async {
    if ((await getFontPreference()) == 'Normal') {
      return normalTFontAumentadaPFont;
    }
    return aumentadaTFont;
  }

  Future<double> getSTFont() async {
    if ((await getFontPreference()) == 'Normal') {
      return normalSTFont;
    }
    return aumentadaSTFont;
  }

  Future<Color> getSecondary() async {
    final theme = await getTheme();
    if (theme == 'Dark') {
      return Colors.black;
    }
    return secondary;
  }

  Future<Color> getPrimary() async {
    final theme = await getTheme();
    if (theme == 'Dark') {
      return Colors.black;
    }
    return primary.shade900;
  }

  /// Defaults to 'Normal' when nothing was saved yet (in 2020 this
  /// returned null and the settings dropdown had no selected value).
  Future<String> getFontPreference() async {
    return (await SharedPreferences.getInstance()).getString('font') ??
        'Normal';
  }

  /// Defaults to 'Colorido' when nothing was saved yet.
  Future<String> getTheme() async {
    return (await SharedPreferences.getInstance()).getString('theme') ??
        'Colorido';
  }
}
