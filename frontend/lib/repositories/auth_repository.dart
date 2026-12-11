import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../core/services/storage_service.dart';
import '../models/auth_session.dart';
import '../models/user_profile.dart';

/// Repository handling authentication, registration, and session persistence.
class AuthRepository {
  AuthRepository({
    required ApiClient apiClient,
    required StorageService storageService,
  }) : _api = apiClient,
       _storage = storageService;

  final ApiClient _api;
  final StorageService _storage;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      ApiEndpoints.login,
      data: {'email': email.trim(), 'password': password},
    );
    return _persistSessionFromResponse(data);
  }

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      ApiEndpoints.register,
      data: {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    return _persistSessionFromResponse(data);
  }

  Future<void> forgotPassword({required String email}) async {
    await _api.post(
      ApiEndpoints.forgotPassword,
      data: {'email': email.trim()},
    );
  }

  Future<AuthSession> signInWithGoogle({String? idToken}) async {
    final data = await _api.post(
      ApiEndpoints.googleAuth,
      data: {'idToken': ?idToken},
    );
    return _persistSessionFromResponse(data);
  }

  Future<AuthSession> restoreSession() async {
    if (_storage.getGuestPreviewMode()) {
      return const AuthSession(isGuestPreview: true);
    }

    final token = _storage.getToken();
    if (token == null || token.isEmpty) {
      return const AuthSession();
    }

    final data = await _api.get(ApiEndpoints.currentUser);
    if (data is Map<String, dynamic>) {
      final user = data['user'] is Map<String, dynamic>
          ? UserProfile.fromJson(data['user'] as Map<String, dynamic>)
          : UserProfile.fromJson(data);
      return AuthSession(
        token: token,
        refreshToken: _storage.getRefreshToken(),
        user: user,
      );
    }
    return const AuthSession();
  }

  Future<void> enterGuestPreview() async {
    await _storage.clearSession();
    await _storage.setGuestPreviewMode(true);
  }

  Future<void> logout() async {
    final token = _storage.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        await _api.post(ApiEndpoints.logout);
      } catch (_) {
        // Always clear local session even if backend logout request fails.
      }
    }
    await _storage.clearSession();
  }

  Future<bool> checkHealth() async {
    await _api.get(ApiEndpoints.health);
    return true;
  }

  Future<AuthSession> _persistSessionFromResponse(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      return const AuthSession();
    }
    final session = AuthSession.fromJson(data);
    if (session.token != null && session.token!.isNotEmpty) {
      await _storage.saveToken(session.token!);
    }
    await _storage.saveRefreshToken(session.refreshToken);
    await _storage.setGuestPreviewMode(false);
    return session;
  }
}
