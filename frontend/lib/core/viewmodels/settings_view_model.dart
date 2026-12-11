import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsViewModel extends ChangeNotifier {
  ThemeMode themeMode = ThemeMode.light;
  Locale locale = const Locale('en');
  bool notificationsEnabled = true;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode =
        prefs.getBool('dark_mode') == true ? ThemeMode.dark : ThemeMode.light;
    locale = Locale(prefs.getString('locale') ?? 'en');
    notificationsEnabled = prefs.getBool('notifications') ?? true;
    notifyListeners();
  }

  Future<void> setDark(bool value) async {
    themeMode = value ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
    notifyListeners();
  }

  Future<void> setLocale(String value) async {
    locale = Locale(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('locale', value);
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications', value);
    notifyListeners();
  }
}
