/// REST API endpoint path definitions for backend integration.
abstract final class ApiEndpoints {
  // Health & Auth
  static const String health = '/health';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String googleAuth = '/auth/google';
  static const String logout = '/auth/logout';
  static const String currentUser = '/auth/me';

  // Resumes
  static const String resumes = '/resumes';
  static const String uploadResume = '/resumes/upload';
  static String resumeById(String id) => '/resumes/$id';
  static String replaceResume(String id) => '/resumes/$id/replace';

  // Analysis
  static String analyzeResume(String resumeId) => '/resumes/$resumeId/analyze';
  static String analysisById(String analysisId) => '/analyses/$analysisId';
  static const String analysisHistory = '/analyses';

  // Jobs
  static const String jobs = '/jobs';
  static String jobById(String id) => '/jobs/$id';
  static String applyJob(String id) => '/jobs/$id/apply';
  static String saveJob(String id) => '/jobs/$id/save';
  static const String appliedJobs = '/jobs/applied';
  static const String savedJobs = '/jobs/saved';

  // Interview Preparation & Resume Builder
  static const String interviewQuestions = '/interview/questions';
  static const String mockInterviewEvaluate = '/interview/mock/evaluate';
  static const String careerGuidance = '/interview/guidance';
  static const String resumeDraft = '/resume-builder/draft';

  // Profile & Dashboard
<<<<<<< Updated upstream
  static const String profile = '/profile';
  static const String dashboardStats = '/dashboard/stats';
=======
  static const String profile = '/candidates/profile';
  static const String dashboardStats = '/dashboard/candidate';
  static const String adminDashboardStats = '/dashboard/admin';
>>>>>>> Stashed changes

  // Progress Tracking
  static const String progressOverview = '/progress';
}
