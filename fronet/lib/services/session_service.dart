import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const String _userKey = 'user_data';
  static const String _tokenKey = 'session_token';
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static Future<void> saveSession(
    Map<String, dynamic> userData,
    String token,
  ) async {
    await _secureStorage.write(key: _tokenKey, value: token);
    try {
      await saveUser(userData);
    } catch (_) {
      await _secureStorage.delete(key: _tokenKey);
      rethrow;
    }
  }

  static Future<void> saveUser(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(userData));
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userString = prefs.getString(_userKey);
    if (userString == null) return null;

    try {
      final decoded = jsonDecode(userString);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on FormatException {
      return null;
    }
    return null;
  }

  static Future<String?> getToken() {
    return _secureStorage.read(key: _tokenKey);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await _secureStorage.delete(key: _tokenKey);
  }
}
