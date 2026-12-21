import 'user_profile.dart';

/// Authentication session state for the portal.
class AuthSession {
  const AuthSession({
    this.token,
    this.refreshToken,
    this.user,
    this.isGuestPreview = false,
  });

  final String? token;
  final String? refreshToken;
  final UserProfile? user;
  final bool isGuestPreview;

  bool get isAuthenticated => token != null && token!.isNotEmpty && user != null;

  bool get canAccessPortal => isAuthenticated || isGuestPreview;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'];
    return AuthSession(
      token: json['token']?.toString() ?? json['accessToken']?.toString(),
      refreshToken: json['refreshToken']?.toString(),
      user: userMap is Map<String, dynamic>
          ? UserProfile.fromJson(userMap)
          : null,
      isGuestPreview: false,
    );
  }

  AuthSession copyWith({
    String? token,
    String? refreshToken,
    UserProfile? user,
    bool? isGuestPreview,
  }) {
    return AuthSession(
      token: token ?? this.token,
      refreshToken: refreshToken ?? this.refreshToken,
      user: user ?? this.user,
      isGuestPreview: isGuestPreview ?? this.isGuestPreview,
    );
  }
}
