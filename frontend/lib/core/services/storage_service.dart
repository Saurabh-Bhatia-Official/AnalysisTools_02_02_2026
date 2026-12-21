import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

abstract interface class SecureTokenStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Persists authentication tokens, API base URL, and user preferences.
class StorageService {
  StorageService([this._prefs, this._secureTokenStore]);

  final SharedPreferences? _prefs;
  final SecureTokenStore? _secureTokenStore;
  final Map<String, Object> _memoryFallback = {};

  static Future<StorageService> create({
    SecureTokenStore? secureTokenStore,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(
      prefs,
      secureTokenStore ??
          _FlutterSecureTokenStore(const FlutterSecureStorage()),
    );
    await storage._migrateLegacySession();
    storage.getApiBaseUrl();
    return storage;
  }

  Future<String?> getToken() => _readSessionValue(AppConstants.tokenKey);

  Future<void> saveToken(String token) async {
    await _writeSessionValue(AppConstants.tokenKey, token);
  }

  Future<String?> getRefreshToken() =>
      _readSessionValue(AppConstants.refreshTokenKey);

  Future<void> saveRefreshToken(String? token) async {
    if (token == null) {
      await _removeSessionValue(AppConstants.refreshTokenKey);
      return;
    }
    await _writeSessionValue(AppConstants.refreshTokenKey, token);
  }

  String getApiBaseUrl() {
    final savedUrl =
        _prefs?.getString(AppConstants.apiBaseUrlKey) ??
        _memoryFallback[AppConstants.apiBaseUrlKey] as String?;
    return AppConstants.normalizeApiBaseUrl(
      savedUrl ?? AppConstants.defaultApiBaseUrl,
    );
  }

  Future<void> saveApiBaseUrl(String url) async {
    final normalized = AppConstants.normalizeApiBaseUrl(url);
    if (_prefs != null) {
      await _prefs.setString(AppConstants.apiBaseUrlKey, normalized);
    } else {
      _memoryFallback[AppConstants.apiBaseUrlKey] = normalized;
    }
  }

  bool getGuestPreviewMode() {
    return _prefs?.getBool(AppConstants.guestPreviewKey) ??
        (_memoryFallback[AppConstants.guestPreviewKey] as bool?) ??
        false;
  }

  Future<void> setGuestPreviewMode(bool value) async {
    if (_prefs != null) {
      await _prefs.setBool(AppConstants.guestPreviewKey, value);
    } else {
      _memoryFallback[AppConstants.guestPreviewKey] = value;
    }
  }

  bool getBoolSetting(String key, {bool defaultValue = true}) {
    return _prefs?.getBool(key) ??
        (_memoryFallback[key] as bool?) ??
        defaultValue;
  }

  Future<void> setBoolSetting(String key, bool value) async {
    if (_prefs != null) {
      await _prefs.setBool(key, value);
    } else {
      _memoryFallback[key] = value;
    }
  }

  Future<void> clearSession() async {
    await _removeSessionValue(AppConstants.tokenKey);
    await _removeSessionValue(AppConstants.refreshTokenKey);
    await setGuestPreviewMode(false);
  }

  Future<String?> _readSessionValue(String key) async {
    if (_secureTokenStore != null) {
      return _secureTokenStore.read(key);
    }
    return _memoryFallback[key] as String?;
  }

  Future<void> _writeSessionValue(String key, String value) async {
    if (_secureTokenStore != null) {
      await _secureTokenStore.write(key, value);
    } else {
      _memoryFallback[key] = value;
    }
    await _prefs?.remove(key);
  }

  Future<void> _removeSessionValue(String key) async {
    if (_secureTokenStore != null) {
      await _secureTokenStore.delete(key);
    } else {
      _memoryFallback.remove(key);
    }
    await _prefs?.remove(key);
  }

  Future<void> _migrateLegacySession() async {
    if (_prefs == null || _secureTokenStore == null) return;

    for (final key in [AppConstants.tokenKey, AppConstants.refreshTokenKey]) {
      final legacyValue = _prefs.getString(key);
      if (legacyValue == null) continue;

      final secureValue = await _secureTokenStore.read(key);
      if (secureValue == null) {
        await _secureTokenStore.write(key, legacyValue);
      }
      await _prefs.remove(key);
    }
  }

}

class _FlutterSecureTokenStore implements SecureTokenStore {
  const _FlutterSecureTokenStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
