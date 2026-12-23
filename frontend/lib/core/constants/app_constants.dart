/// Application-wide configuration constants and upload constraints.
abstract final class AppConstants {
  static const String appName = 'JobPortal+';
  static const String appSubtitle =
      'Job Portal with Job-Specific AI Resume Analyzer';

  static const String defaultApiBaseUrl = 'http://localhost:8080/api/v1';

  // Resume upload validation constraints
  static const int maxResumeSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const List<String> allowedResumeExtensions = ['pdf', 'doc', 'docx'];

  // Storage keys
  static const String tokenKey = 'auth_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String apiBaseUrlKey = 'api_base_url';
  static const String guestPreviewKey = 'guest_preview_mode';
  static const String emailAlertsKey = 'pref_email_alerts';
  static const String jobMatchAlertsKey = 'pref_job_match_alerts';
  static const String weeklyDigestKey = 'pref_weekly_digest';
  static const String pushAlertsKey = 'pref_push_alerts';
  static const String profileDiscoverableKey = 'privacy_profile_discoverable';
  static const String showContactDetailsKey = 'privacy_show_contact_details';
  static const String openToWorkKey = 'privacy_open_to_work';

  // Layout dimensions
  static const double sidebarExpandedWidth = 264;
  static const double sidebarCollapsedWidth = 80;
  static const double cardRadius = 16;
  static const double buttonRadius = 12;
  static const double inputRadius = 12;
}
