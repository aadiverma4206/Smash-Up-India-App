import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class PreferencesService {
  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> setThemeMode(String mode) async {
    await _prefs.setString(AppConstants.themeKey, mode);
  }

  String getThemeMode() {
    return _prefs.getString(AppConstants.themeKey) ?? 'light';
  }

  Future<void> setOnboardingCompleted() async {
    await _prefs.setBool(AppConstants.onboardingCompletedKey, true);
  }

  bool isOnboardingCompleted() {
    return _prefs.getBool(AppConstants.onboardingCompletedKey) ?? false;
  }

  String? getString(String key) {
    return _prefs.getString(key);
  }

  Future<bool> setString(String key, String value) async {
    return await _prefs.setString(key, value);
  }

  Future<void> clearUserData() async {
    final keys = _prefs.getKeys();
    for (final key in keys) {
      if (key != AppConstants.themeKey &&
          key != AppConstants.onboardingCompletedKey) {
        await _prefs.remove(key);
      }
    }
  }

  Future<void> clearAll() async {
    await _prefs.clear();
  }
}
