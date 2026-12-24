import 'dart:convert';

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

  static const String localProfileKey = 'local_profile_v1';
  static const String localProfileExtrasKey = 'local_profile_extras_v1';
  static const String localSavedJobsKey = 'local_saved_jobs_v1';
  static const String localJobFiltersKey = 'local_job_filters_v1';
  static const String localApplyDraftsKey = 'local_apply_drafts_v1';

  String? getString(String key) {
    return _prefs?.getString(key) ?? _memoryFallback[key] as String?;
  }

  Future<void> setString(String key, String value) async {
    if (_prefs != null) {
      await _prefs.setString(key, value);
    } else {
      _memoryFallback[key] = value;
    }
  }

  Future<void> removeKey(String key) async {
    _memoryFallback.remove(key);
    await _prefs?.remove(key);
  }

  Map<String, dynamic>? getJsonMap(String key) {
    final raw = getString(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> setJsonMap(String key, Map<String, dynamic> value) =>
      setString(key, jsonEncode(value));

  List<Map<String, dynamic>> getJsonList(String key) {
    final raw = getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> setJsonList(String key, List<Map<String, dynamic>> value) =>
      setString(key, jsonEncode(value));

  Future<void> clearLocalCache() async {
    for (final key in [
      localProfileKey,
      localProfileExtrasKey,
      localSavedJobsKey,
      localJobFiltersKey,
      localApplyDraftsKey,
    ]) {
      await removeKey(key);
    }
  }

  Future<void> clearSession() async {
    await _removeSessionValue(AppConstants.tokenKey);
    await _removeSessionValue(AppConstants.refreshTokenKey);
    await setGuestPreviewMode(false);
  }

  Future<void> cacheSavedJobs(List<Map<String, dynamic>> jobs) async {
    final encoded = jsonEncode(jobs);
    if (_prefs != null) {
      await _prefs.setString(AppConstants.savedJobsCacheKey, encoded);
    } else {
      _memoryFallback[AppConstants.savedJobsCacheKey] = encoded;
    }
  }

  List<Map<String, dynamic>> getCachedSavedJobs() {
    final encoded = _prefs?.getString(AppConstants.savedJobsCacheKey) ??
        _memoryFallback[AppConstants.savedJobsCacheKey] as String?;
    if (encoded == null || encoded.isEmpty) return const [];
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((item) => item.map(
                (key, value) => MapEntry(key.toString(), value),
              ))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> clearProfileCache() async {
    if (_prefs != null) {
      await _prefs.remove(AppConstants.profileCacheKey);
      await _prefs.remove(AppConstants.savedJobsCacheKey);
      await _prefs.remove(AppConstants.profileAvailabilityKey);
      await _prefs.remove(AppConstants.hidePhoneKey);
      await _prefs.remove(AppConstants.hideEmailKey);
    } else {
      _memoryFallback.remove(AppConstants.profileCacheKey);
      _memoryFallback.remove(AppConstants.savedJobsCacheKey);
      _memoryFallback.remove(AppConstants.profileAvailabilityKey);
      _memoryFallback.remove(AppConstants.hidePhoneKey);
      _memoryFallback.remove(AppConstants.hideEmailKey);
    }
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
