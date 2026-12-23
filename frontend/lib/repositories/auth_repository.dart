import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../core/services/api_exception.dart';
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

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await _api.post(
      ApiEndpoints.register,
      data: {
        'name': fullName.trim(),
        'email': email.trim(),
        'password': password,
      },
    );
    _requireMessage(data, 'Registration response');
  }

  Future<void> verifyEmail({required String email, required String otp}) async {
    _requireMessage(
      await _api.post(
        ApiEndpoints.verifyEmail,
        data: {'email': email.trim(), 'otp': otp.trim()},
      ),
      'Email verification response',
    );
  }

  Future<void> resendVerificationOtp({required String email}) async {
    _requireMessage(
      await _api.post(
        ApiEndpoints.resendVerificationOtp,
        data: {'email': email.trim()},
      ),
      'Verification resend response',
    );
  }

  Future<void> forgotPassword({required String email}) async {
    _requireMessage(
      await _api.post(
        ApiEndpoints.forgotPassword,
        data: {'email': email.trim()},
      ),
      'Password recovery response',
    );
  }

  Future<String> verifyPasswordResetOtp({
    required String email,
    required String otp,
  }) async {
    final data = await _api.post(
      ApiEndpoints.verifyResetOtp,
      data: {'email': email.trim(), 'otp': otp.trim()},
    );
    if (data is! Map<String, dynamic> ||
        data['resetToken'] is! String ||
        (data['resetToken'] as String).trim().isEmpty) {
      throw const FormatException(
        'Password reset response did not include an authorization token.',
      );
    }
    return (data['resetToken'] as String).trim();
  }

  Future<void> resendPasswordResetOtp({required String email}) async {
    _requireMessage(
      await _api.post(
        ApiEndpoints.resendResetOtp,
        data: {'email': email.trim()},
      ),
      'Password reset resend response',
    );
  }

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    _requireMessage(
      await _api.post(
        ApiEndpoints.resetPassword,
        data: {'resetToken': resetToken, 'newPassword': newPassword},
      ),
      'Password reset response',
    );
  }

  Future<AuthSession> restoreSession() async {
    if (_storage.getGuestPreviewMode()) {
      return const AuthSession(isGuestPreview: true);
    }

    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      return const AuthSession();
    }

    try {
      final data = await _api.get(ApiEndpoints.currentUser);
      if (data is! Map<String, dynamic>) {
        throw const FormatException(
          'Unexpected current-user response from API.',
        );
      }

      final userData = data['user'] ?? data;
      if (userData is! Map<String, dynamic>) {
        throw const FormatException(
          'Unexpected current-user response from API.',
        );
      }

      final user = UserProfile.fromJson(userData);
      if (user.id.isEmpty || user.fullName.isEmpty || user.email.isEmpty) {
        throw const FormatException(
          'Current-user response is missing required user details.',
        );
      }

      return AuthSession(
        token: token,
        refreshToken: await _storage.getRefreshToken(),
        user: user,
      );
    } on ApiException catch (error) {
      if (!error.isUnauthorized) rethrow;

      await _storage.clearSession();
      return const AuthSession();
    }
  }

  Future<void> enterGuestPreview() async {
    await _storage.clearSession();
    await _storage.setGuestPreviewMode(true);
  }

  Future<void> logout() async {
    final token = await _storage.getToken();
    try {
      if (token != null && token.isNotEmpty) {
        await _api.post(ApiEndpoints.logout, authToken: token);
      }
    } finally {
      await _storage.clearSession();
    }
  }

  Future<bool> checkHealth() async {
    final data = await _api.get(ApiEndpoints.health);
    if (data is! Map<String, dynamic> || data['status'] != 'UP') {
      throw const FormatException('Unexpected health-check response from API.');
    }
    return true;
  }

  Future<AuthSession> _persistSessionFromResponse(dynamic data) async {
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Unexpected authentication response from API.',
      );
    }
    final token = data['token'] ?? data['accessToken'];
    final userData = data['user'];
    if (token is! String || token.trim().isEmpty) {
      throw const FormatException(
        'Authentication response is missing a valid token.',
      );
    }
    if (userData is! Map<String, dynamic>) {
      throw const FormatException(
        'Authentication response is missing user details.',
      );
    }

    final userId = userData['id'];
    final fullName = userData['fullName'] ?? userData['name'];
    final email = userData['email'];
    final role = userData['role'];
    if ((userId is! String && userId is! num) ||
        fullName is! String ||
        fullName.trim().isEmpty ||
        email is! String ||
        email.trim().isEmpty ||
        role is! String ||
        role.trim().isEmpty) {
      throw const FormatException(
        'Authentication response contains invalid user details.',
      );
    }

    final session = AuthSession.fromJson({...data, 'token': token.trim()});
    final user = session.user;
    if (session.token == null ||
        session.token!.isEmpty ||
        user == null ||
        user.id.isEmpty ||
        user.fullName.isEmpty ||
        user.email.isEmpty) {
      throw const FormatException(
        'Authentication response is missing required session details.',
      );
    }

    await _storage.saveToken(session.token!);
    await _storage.saveRefreshToken(session.refreshToken);
    await _storage.setGuestPreviewMode(false);
    return session;
  }

  void _requireMessage(dynamic data, String responseName) {
    if (data is! Map<String, dynamic> ||
        data['message'] is! String ||
        (data['message'] as String).trim().isEmpty) {
      throw FormatException('Unexpected $responseName from API.');
    }
  }
}
