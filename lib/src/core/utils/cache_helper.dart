import 'package:shared_preferences/shared_preferences.dart';

class CacheHelper {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static Future<bool> saveData({
    required String key,
    required dynamic value,
  }) async {
    if (value is String) return await _prefs!.setString(key, value);
    if (value is int) return await _prefs!.setInt(key, value);
    if (value is bool) return await _prefs!.setBool(key, value);
    if (value is double) return await _prefs!.setDouble(key, value);
    return false;
  }

  static dynamic getData({required String key}) {
    return _prefs?.get(key);
  }

  static Future<bool> removeData({required String key}) async {
    return await _prefs!.remove(key);
  }

  // Specific helper for onboarding
  static const String _onboardingKey = 'onboarding_done';

  static bool isOnboardingDone() {
    return getData(key: _onboardingKey) ?? false;
  }

  static Future<void> setOnboardingDone() async {
    await saveData(key: _onboardingKey, value: true);
  }
}
