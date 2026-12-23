import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analysis_results/screens/analysis_results_screen.dart';
import '../../features/admin/screens/admin_users_screen.dart';
import '../../features/admin/screens/job_moderation_screen.dart';
import '../../features/authentication/providers/auth_provider.dart';
import '../../features/authentication/screens/auth_screen.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/new_password_screen.dart';
import '../../features/authentication/screens/otp_verification_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/interview_preparation/screens/interview_prep_screen.dart';
import '../../features/job_matching/screens/admin_jobs_screen.dart';
import '../../features/job_matching/screens/application_history_screen.dart';
import '../../features/job_matching/screens/job_details_screen.dart';
import '../../features/job_matching/screens/matching_jobs_screen.dart';
import '../../features/job_matching/screens/saved_applied_jobs_screen.dart';
import '../../features/notifications/screens/notification_center_screen.dart';
import '../../features/job_alerts/screens/job_alerts_screen.dart';
import '../../models/job_listing.dart';
import '../../models/job_application.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/profile/screens/profile_setup_screen.dart';
import '../../features/progress_tracking/screens/progress_tracking_screen.dart';
import '../../features/resume_analysis/screens/resume_analysis_screen.dart';
import '../../features/resume_analysis/screens/ai_provider_keys_screen.dart';
import '../../features/resume_upload/screens/my_resumes_screen.dart';
import '../../features/resume_upload/screens/resume_upload_screen.dart';
import '../widgets/app_shell.dart';
import 'app_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

CustomTransitionPage<void> _buildTransitionPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 220),
    reverseTransitionDuration: const Duration(milliseconds: 180),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.015, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen(authProvider, (_, _) {
    refreshNotifier.trigger();
  });

  return GoRouter(
    initialLocation: AppRoutes.auth,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      if (authState.isLoading && authState.value == null) {
        return null;
      }

      final session = authState.value;
      final canAccess = session?.canAccessPortal ?? false;
      final onAuth = state.matchedLocation == AppRoutes.auth;
      final isPublicAuthFlow = {
        AppRoutes.verifyEmail,
        AppRoutes.forgotPassword,
        AppRoutes.verifyResetOtp,
        AppRoutes.newPassword,
      }.contains(state.matchedLocation);

      if ({
            AppRoutes.adminJobs,
            AppRoutes.adminUsers,
            AppRoutes.jobModeration,
          }.contains(state.matchedLocation) &&
          session?.user?.role != 'ADMIN') {
        return session?.isAuthenticated == true
            ? AppRoutes.dashboard
            : AppRoutes.auth;
      }
      if ({
            AppRoutes.jobAlerts,
            AppRoutes.myResumes,
            AppRoutes.uploadResume,
            AppRoutes.appliedJobs,
            AppRoutes.savedJobs,
            AppRoutes.interviewPrep,
            AppRoutes.progress,
          }.contains(state.matchedLocation) &&
          session?.user?.role == 'ADMIN') {
        return AppRoutes.dashboard;
      }
      if (state.matchedLocation == AppRoutes.jobAlerts &&
          session?.user?.role != 'CANDIDATE') {
        return AppRoutes.dashboard;
      }
      if (!canAccess && !onAuth && !isPublicAuthFlow) {
        return AppRoutes.auth;
      }
      if (canAccess && onAuth) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.auth,
        pageBuilder: (context, state) {
          final verified = state.uri.queryParameters['verified'] == 'true';
          final reset = state.uri.queryParameters['reset'] == 'true';
          final completeProfile =
              state.uri.queryParameters['completeProfile'] == 'true';
          return _buildTransitionPage(
            state: state,
            child: AuthScreen(
              successMessage: verified
                  ? 'Email verified. You can now sign in.'
                  : reset
                  ? 'Password reset. Sign in with your new password.'
                  : null,
              completeProfileAfterLogin: completeProfile,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: OtpVerificationScreen(
            email: state.extra is String ? state.extra! as String : '',
            isPasswordReset: false,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: ForgotPasswordScreen(
            initialEmail: state.extra is String ? state.extra! as String : '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyResetOtp,
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: OtpVerificationScreen(
            email: state.extra is String ? state.extra! as String : '',
            isPasswordReset: true,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.newPassword,
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: NewPasswordScreen(
            resetToken: state.extra is String ? state.extra! as String : '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.createProfile,
        pageBuilder: (context, state) => _buildTransitionPage(
          state: state,
          child: const ProfileSetupScreen(),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentPath: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.uploadResume,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const ResumeUploadScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.myResumes,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const MyResumesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.analysis,
            pageBuilder: (context, state) {
              final extra = state.extra;
              return _buildTransitionPage(
                state: state,
                child: ResumeAnalysisScreen(
                  targetJob: extra is JobListing ? extra : null,
                  initialResumeId: extra is String ? extra : null,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.aiProviderKeys,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const AIProviderKeysScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.analysisResults,
            pageBuilder: (context, state) {
              final extra = state.extra;
              return _buildTransitionPage(
                state: state,
                child: AnalysisResultsScreen(
                  targetJob: extra is JobListing ? extra : null,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.jobs,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const MatchingJobsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminJobs,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const AdminJobsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminUsers,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const AdminUsersScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.jobModeration,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const JobModerationScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.jobDetails,
            pageBuilder: (context, state) {
              final extra = state.extra;
              return _buildTransitionPage(
                state: state,
                child: JobDetailsScreen(
                  job: extra is JobListing ? extra : null,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.appliedJobs,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const SavedAppliedJobsScreen(showApplied: true),
            ),
          ),
          GoRoute(
            path: AppRoutes.applicationHistoryPath,
            pageBuilder: (context, state) {
              final applicationId = state.pathParameters['applicationId']!;
              final extra = state.extra;
              return _buildTransitionPage(
                state: state,
                child: ApplicationHistoryScreen(
                  applicationId: applicationId,
                  application: extra is JobApplication ? extra : null,
                ),
              );
            },
          ),
          GoRoute(
            path: AppRoutes.savedJobs,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const SavedAppliedJobsScreen(showApplied: false),
            ),
          ),
          GoRoute(
            path: AppRoutes.notifications,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const NotificationCenterScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.jobAlerts,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const JobAlertsScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.interviewPrep,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const InterviewPrepScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.progress,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const ProgressTrackingScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const ProfileScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (context, state) => _buildTransitionPage(
              state: state,
              child: const SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
