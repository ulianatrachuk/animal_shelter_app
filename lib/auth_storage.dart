import 'package:shared_preferences/shared_preferences.dart';

class AuthStorage {
  static const String profileIdKey = 'profile_id';
  static const String isLoggedInKey = 'is_logged_in';

  static Future<void> saveLogin(int profileId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(profileIdKey, profileId);
    await prefs.setBool(isLoggedInKey, true);
  }

  static Future<int?> getProfileId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(profileIdKey);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(isLoggedInKey) ?? false;
  }

  static Future<void> clearLogin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(profileIdKey);
    await prefs.remove(isLoggedInKey);
  }
}
