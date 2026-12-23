/// REST API endpoint path definitions for backend integration.
abstract final class ApiEndpoints {
  // Health & Auth
  static const String health = '/health';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String currentUser = '/auth/me';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String verifyEmail = '/auth/verify-email';
  static const String resendVerificationOtp = '/auth/resend-verification-otp';
  static const String forgotPassword = '/auth/forgot-password';
  static const String verifyResetOtp = '/auth/verify-reset-otp';
  static const String resendResetOtp = '/auth/resend-reset-otp';
  static const String resetPassword = '/auth/reset-password';

  // Resumes
  static const String resumes = '/resumes/history';
  static const String uploadResume = '/resumes/upload';
  static const String defaultResumeCurrent = '/resumes/default';
  static const String resumePins = '/resumes/pins';
  static String resumeById(String id) => '/resumes/$id';
  static String replaceResume(String id) => '/resumes/$id/replace';
  static String defaultResume(String id) => '/resumes/$id/default';
  static String downloadResume(String id) => '/resumes/$id/download';
  static String previewResume(String id) => '/resumes/$id/preview';
  static String resumeVersions(String id) => '/resumes/$id/versions';
  static String pinResume(String id) => '/resumes/$id/pin';

  // Analysis
  static const String analyzeResume = '/ai/resume/analyze';
  static String analysisById(String analysisId) => '/ai/analyses/$analysisId';
  static const String analysisHistory = '/ai/analyses';
  static String analysisPdf(String analysisId) =>
      '/ai/analyses/$analysisId/pdf';

  // AI provider API keys & model discovery
  static const String aiProviderKeys = '/ai/keys';
  static const String aiModels = '/ai/models';
  static String aiProviderKey(String id) => '/ai/keys/$id';
  static String aiProviderKeyStatus(String id, {required bool active}) =>
      '/ai/keys/$id/${active ? 'activate' : 'deactivate'}';

  // Jobs
  static const String jobCollection = '/jobs';
  static const String jobs = '/jobs/search';
  static const String publishedJobs = '/jobs/published';
  static const String myJobs = '/jobs/my-jobs';
  static String jobById(String id) => '/jobs/$id';
  static String applyJob(String id) => '/applications/jobs/$id';
  static String applicationHistory(String id) => '/applications/$id/history';
  static String withdrawApplication(String id) => '/applications/$id/withdraw';
  static String saveJob(String id) => '/jobs/$id/save';
  static String unsaveJob(String id) => '/jobs/$id/save';
  static String publishJob(String id) => '/jobs/$id/publish';
  static String closeJob(String id) => '/jobs/$id/close';
  static String jobStatus(String id) => '/jobs/$id/status';
  static const String appliedJobs = '/applications/my-applications';
  static const String savedJobs = '/jobs/saved';
  static const String jobRecommendations = '/jobs/recommendations';
  static const String trendingJobs = '/jobs/trending';
  static String similarJobs(String id) => '/jobs/$id/similar';

  // Administrator moderation and user management
  static const String adminUsers = '/admin/users';
  static String adminUserStatus(String id) => '/admin/users/$id/status';
  static String adminUserRole(String id) => '/admin/users/$id/role';
  static const String adminJobs = '/admin/jobs';
  static String adminJobModeration(String id) => '/admin/jobs/$id/moderation';

  // In-app notifications and job alert subscriptions
  static const String notifications = '/notifications';
  static const String notificationDevices = '/notifications/devices';
  static const String notificationDevicesUnregister =
      '/notifications/devices/unregister';
  static const String notificationDispatchStatus =
      '/notifications/dispatch-status';
  static String notificationDevice(String id) => '/notifications/devices/$id';
  static const String notificationUnreadCount = '/notifications/unread-count';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationById(String id) => '/notifications/$id';
  static const String jobAlerts = '/job-alerts';
  static String jobAlertById(String id) => '/job-alerts/$id';
  static String jobAlertStatus(String id) => '/job-alerts/$id/status';

  // Interview Preparation & Resume Builder
  static const String interviewGenerate = '/ai/interview/generate';
  static const String interviewEvaluate = '/ai/interview/evaluate';
  static const String interviewHistory = '/ai/interview/history';
  static const String careerGuidance = '/ai/career-guidance';
  static const String resumeDraft = '/resume-builder/draft';
  static const String resumeDraftPdf = '/resume-builder/draft/pdf';

  // Profile, Recruiter, Endorsements, Preferences & Dashboard
  static const String profile = '/candidates/profile';
  static const String recruiterProfile = '/recruiter/profile';
  static String recruiterPublicProfile(String id) => '/recruiter/$id/profile';
  static const String preferences = '/preferences';
  static const String endorsements = '/endorsements';
  static const String myEndorsements = '/endorsements/me';
  static String candidateEndorsements(String id) =>
      '/endorsements/candidate/$id';
  static String endorsementById(String id) => '/endorsements/$id';
  static const String dashboardStats = '/dashboard/candidate';
  static const String adminDashboardStats = '/dashboard/admin';

  // Progress Tracking
  static const String progressOverview = '/progress';
}
