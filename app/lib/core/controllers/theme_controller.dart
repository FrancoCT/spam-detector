import 'package:flutter/material.dart';

/// Controlador ligero para alternar entre modo claro y modo oscuro.
class ThemeController extends ChangeNotifier {
  ThemeController({ThemeMode initialMode = ThemeMode.light})
    : _themeMode = initialMode;

  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void setDarkMode(bool enabled) {
    final nextMode = enabled ? ThemeMode.dark : ThemeMode.light;
    if (nextMode != _themeMode) {
      _themeMode = nextMode;
      notifyListeners();
    }
  }

  void toggleTheme() => setDarkMode(!isDarkMode);
}
