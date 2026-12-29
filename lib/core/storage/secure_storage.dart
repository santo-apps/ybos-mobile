import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class KeyValueStorage {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
  Future<void> deleteAll();
}

class FlutterSecureKeyValueStorage implements KeyValueStorage {
  FlutterSecureKeyValueStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock,
              ),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);

  @override
  Future<void> deleteAll() => _storage.deleteAll();
}

class SecureStorageService {
  SecureStorageService({KeyValueStorage? storage})
      : _storage = storage ?? FlutterSecureKeyValueStorage();

  static const String _tokenKey = 'ybos_auth_token';
  static const String _expiresAtKey = 'ybos_token_expires_at';
  static const String _userKey = 'ybos_cached_user';
  static const String _sessionKey = 'ybos_cached_session';
  static const String _apiBaseUrlKey = 'ybos_api_base_url';

  final KeyValueStorage _storage;

  Future<void> saveApiBaseUrl(String? url) async {
    final trimmed = (url ?? '').trim();
    if (trimmed.isEmpty) {
      await _storage.delete(_apiBaseUrlKey);
    } else {
      await _storage.write(_apiBaseUrlKey, trimmed);
    }
  }

  Future<String?> getApiBaseUrl() => _storage.read(_apiBaseUrlKey);

  Future<void> saveToken(String token, {String? expiresAt}) async {
    await _storage.write(_tokenKey, token);
    if (expiresAt != null && expiresAt.isNotEmpty) {
      await _storage.write(_expiresAtKey, expiresAt);
    } else {
      await _storage.delete(_expiresAtKey);
    }
  }

  Future<String?> getToken() => _storage.read(_tokenKey);

  Future<String?> getExpiresAt() => _storage.read(_expiresAtKey);

  Future<void> saveUserJson(Map<String, dynamic> userJson) async {
    await _storage.write(_userKey, jsonEncode(userJson));
  }

  Future<Map<String, dynamic>?> getUserJson() async {
    final raw = await _storage.read(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> saveSessionJson(Map<String, dynamic>? sessionJson) async {
    if (sessionJson == null) {
      await _storage.delete(_sessionKey);
      return;
    }
    await _storage.write(_sessionKey, jsonEncode(sessionJson));
  }

  Future<Map<String, dynamic>?> getSessionJson() async {
    final raw = await _storage.read(_sessionKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> clearAuth() async {
    await _storage.delete(_tokenKey);
    await _storage.delete(_expiresAtKey);
    await _storage.delete(_userKey);
    await _storage.delete(_sessionKey);
  }
}
