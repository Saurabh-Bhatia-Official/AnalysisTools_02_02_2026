/// Application-wide configuration constants and upload constraints.
abstract final class AppConstants {
  static const String appName = 'JobPortal+';
  static const String appSubtitle =
      'Job Portal with Job-Specific AI Resume Analyzer';

  static const String appEnvironment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );
  static const String configuredApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
  );
  static bool get isProduction =>
      appEnvironment.toLowerCase() == 'production' ||
      appEnvironment.toLowerCase() == 'prod';

  static String get defaultApiBaseUrl {
    final configuredUrl = configuredApiBaseUrl.trim();
    if (configuredUrl.isEmpty && isProduction) {
      throw StateError(
        'Production builds require API_BASE_URL configured with HTTPS.',
      );
    }
    return normalizeApiBaseUrl(
      configuredUrl.isEmpty ? 'http://localhost:8080/api' : configuredUrl,
      production: isProduction,
    );
  }

  static String normalizeApiBaseUrl(String value, {bool? production}) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'API base URL must be an absolute HTTP(S) URL without credentials, query, or fragment.',
      );
    }
    if ((production ?? isProduction) && uri.scheme.toLowerCase() != 'https') {
      throw const FormatException('Production API base URLs must use HTTPS.');
    }

    final path = uri.path.replaceAll(RegExp(r'/+$'), '');
    return uri.replace(path: path).toString();
  }

  // Resume upload validation constraints
  static const int maxResumeSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedResumeExtensions = ['pdf', 'docx'];

  // Storage keys
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String apiBaseUrlKey = 'api_base_url';
  static const String guestPreviewKey = 'guest_preview_mode';
  static const String emailAlertsKey = 'pref_email_alerts';
  static const String jobMatchAlertsKey = 'pref_job_match_alerts';
  static const String weeklyDigestKey = 'pref_weekly_digest';
  static const String profileAvailabilityKey = 'profile_available';
  static const String hidePhoneKey = 'profile_hide_phone';
  static const String hideEmailKey = 'profile_hide_email';
  static const String savedJobsCacheKey = 'saved_jobs_cache';
  static const String profileCacheKey = 'profile_cache';

  // Layout dimensions
  static const double sidebarExpandedWidth = 264;
  static const double sidebarCollapsedWidth = 80;
  static const double cardRadius = 16;
  static const double buttonRadius = 12;
  static const double inputRadius = 12;
}
