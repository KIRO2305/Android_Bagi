import 'package:flutter/foundation.dart';
import '../services/device_preferences.dart';

class ThemeStore extends ChangeNotifier {
  ThemeStore(this._prefs) : _isDark = _prefs.get('app_theme_dark_mode') == true;
  final DevicePreferences _prefs;
  bool _isDark;
  bool get isDark => _isDark;

  Future<void> changeTheme(bool value) async {
    _isDark = value;
    notifyListeners();
    await _prefs.setBool('app_theme_dark_mode', value);
  }
}
