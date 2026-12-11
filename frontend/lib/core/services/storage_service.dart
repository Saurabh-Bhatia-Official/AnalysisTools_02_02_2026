import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Persists authentication tokens, API base URL, and user preferences.
class StorageService {
  StorageService([this._prefs]);

  final SharedPreferences? _prefs;
  final Map<String, Object> _memoryFallback = {};

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  String? getToken() =>
      _prefs?.getString(AppConstants.tokenKey) ??
      _memoryFallback[AppConstants.tokenKey] as String?;

  Future<void> saveToken(String token) async {
    if (_prefs != null) {
      await _prefs.setString(AppConstants.tokenKey, token);
    } else {
      _memoryFallback[AppConstants.tokenKey] = token;
    }
  }

  String? getRefreshToken() =>
      _prefs?.getString(AppConstants.refreshTokenKey) ??
      _memoryFallback[AppConstants.refreshTokenKey] as String?;

  Future<void> saveRefreshToken(String? token) async {
    if (token == null) {
      await _remove(AppConstants.refreshTokenKey);
      return;
    }
    if (_prefs != null) {
      await _prefs.setString(AppConstants.refreshTokenKey, token);
    } else {
      _memoryFallback[AppConstants.refreshTokenKey] = token;
    }
  }

  String getApiBaseUrl() {
    return _prefs?.getString(AppConstants.apiBaseUrlKey) ??
        (_memoryFallback[AppConstants.apiBaseUrlKey] as String?) ??
        AppConstants.defaultApiBaseUrl;
  }

  Future<void> saveApiBaseUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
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
    await _remove(AppConstants.tokenKey);
    await _remove(AppConstants.refreshTokenKey);
    await setGuestPreviewMode(false);
  }

  Future<void> _remove(String key) async {
    if (_prefs != null) {
      await _prefs.remove(key);
    } else {
      _memoryFallback.remove(key);
    }
  }
}
