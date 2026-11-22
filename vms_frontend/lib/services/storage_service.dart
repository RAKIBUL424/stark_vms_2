import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _keyToken = 'auth_jwt_token';
  static const String _keyUsername = 'auth_username';
  static const String _keyDarkMode = 'app_dark_mode';
  static const String _keyBaseUrl = 'backend_base_url';
  static const String _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

  static String getDefaultBaseUrl() {
    if (_envApiUrl.trim().isNotEmpty) {
      return _envApiUrl.trim();
    }
    if (kIsWeb) {
      return 'https://vms-backend-qfgi.onrender.com';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'https://vms-backend-qfgi.onrender.com';
  }

  static Future<void> saveAuth({required String token, required String username}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUsername, username);
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyToken);
  }

  static Future<String?> getUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUsername);
  }

  static Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUsername);
  }

  static Future<void> saveThemeMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkMode, isDark);
  }

  static Future<bool?> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDarkMode);
  }

  static Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, url);
  }

  static Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_keyBaseUrl);
    if (stored != null && stored.trim().isNotEmpty) {
      return stored.trim();
    }
    return getDefaultBaseUrl();
  }
}
