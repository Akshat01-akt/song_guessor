import 'package:shared_preferences/shared_preferences.dart';

/// Wraps [SharedPreferences] for non-sensitive local flags/values (e.g.
/// "has seen onboarding"). Auth tokens live in [SecureStorageService].
class LocalStorageService {
  LocalStorageService(this._prefs);

  final SharedPreferences _prefs;

  bool getBool(String key, {bool defaultValue = false}) =>
      _prefs.getBool(key) ?? defaultValue;

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);
}
