/// Named route path constants for GoRouter navigation.
abstract final class AppRoutes {
  static const String auth = '/auth';
  static const String verifyEmail = '/verify-email';
  static const String forgotPassword = '/forgot-password';
  static const String verifyResetOtp = '/verify-reset-otp';
  static const String newPassword = '/new-password';
  static const String createProfile = '/create-profile';
  static const String dashboard = '/dashboard';
  static const String uploadResume = '/upload-resume';
  static const String analysis = '/analysis';
  static const String analysisResults = '/analysis-results';
  static const String aiProviderKeys = '/ai-provider-keys';
  static const String jobs = '/jobs';
  static const String adminJobs = '/admin-jobs';
  static const String adminUsers = '/admin-users';
  static const String jobModeration = '/job-moderation';
  static const String jobDetails = '/job-details';
  static const String interviewPrep = '/interview-prep';
  static const String progress = '/progress';
  static const String myResumes = '/my-resumes';
  static const String appliedJobs = '/applied-jobs';
  static const String applicationHistoryPath =
      '/applications/:applicationId/history';
  static String applicationHistory(String id) => '/applications/$id/history';
  static const String savedJobs = '/saved-jobs';
  static const String notifications = '/notifications';
  static const String jobAlerts = '/job-alerts';
  static const String profile = '/profile';
  static const String settings = '/settings';
}
