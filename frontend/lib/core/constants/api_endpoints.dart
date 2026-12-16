/// REST API endpoint path definitions for backend integration.
abstract final class ApiEndpoints {
  // Health & Auth
  static const String health = '/health';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String currentUser = '/auth/me';

  // Resumes
  static const String resumes = '/resumes/history';
  static const String uploadResume = '/resumes/upload';
  static String resumeById(String id) => '/resumes/$id';
  static String replaceResume(String id) => '/resumes/$id/replace';
  static String downloadResume(String id) => '/resumes/$id/download';

  // Analysis
  static const String analyzeResume = '/ai/resume/analyze';
  static String analysisById(String analysisId) => '/ai/analyses/$analysisId';
  static const String analysisHistory = '/ai/analyses';
  static String analysisPdf(String analysisId) =>
      '/ai/analyses/$analysisId/pdf';

  // AI provider API keys
  static const String aiProviderKeys = '/ai/keys';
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
  static String saveJob(String id) => '/jobs/$id/save';
  static String unsaveJob(String id) => '/jobs/$id/save';
  static String publishJob(String id) => '/jobs/$id/publish';
  static String closeJob(String id) => '/jobs/$id/close';
  static const String appliedJobs = '/applications/my-applications';
  static const String savedJobs = '/jobs/saved';

  // Interview Preparation & Resume Builder
  static const String interviewGenerate = '/ai/interview/generate';
  static const String interviewEvaluate = '/ai/interview/evaluate';
  static const String interviewHistory = '/ai/interview/history';
  static const String careerGuidance = '/ai/career-guidance';
  static const String resumeDraft = '/resume-builder/draft';
  static const String resumeDraftPdf = '/resume-builder/draft/pdf';

  // Profile & Dashboard
  static const String profile = '/candidates/profile';
  static const String dashboardStats = '/dashboard/candidate';

  // Progress Tracking
  static const String progressOverview = '/progress';
}
