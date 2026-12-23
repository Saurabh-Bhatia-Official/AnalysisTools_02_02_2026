import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/api_client.dart';
import '../core/services/storage_service.dart';
import 'analysis_repository.dart';
import 'admin_repository.dart';
import 'ai_provider_key_repository.dart';
import 'auth_repository.dart';
import 'interview_repository.dart';
import 'job_repository.dart';
import 'job_alert_repository.dart';
import 'notification_repository.dart';
import 'platform_extensions_repository.dart';
import '../core/services/push_registration_service.dart';
import 'profile_repository.dart';
import 'progress_repository.dart';
import 'resume_repository.dart';

/// Emits an incrementing event when the API client detects an expired session.
class SessionExpirationNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notifyExpired() => state = state + 1;
}

final sessionExpirationProvider =
    NotifierProvider<SessionExpirationNotifier, int>(
      SessionExpirationNotifier.new,
    );

/// Overridden in [main] with initialized preference and secure token storage.
final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    storageService: ref.watch(storageServiceProvider),
    onSessionExpired: () =>
        ref.read(sessionExpirationProvider.notifier).notifyExpired(),
  ),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    storageService: ref.watch(storageServiceProvider),
  ),
);

final resumeRepositoryProvider = Provider<ResumeRepository>(
  (ref) => ResumeRepository(ref.watch(apiClientProvider)),
);

final analysisRepositoryProvider = Provider<AnalysisRepository>(
  (ref) => AnalysisRepository(ref.watch(apiClientProvider)),
);

final aiProviderKeyRepositoryProvider = Provider<AIProviderKeyRepository>(
  (ref) => AIProviderKeyRepository(ref.watch(apiClientProvider)),
);

final jobRepositoryProvider = Provider<JobRepository>(
  (ref) => JobRepository(ref.watch(apiClientProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => AdminRepository(ref.watch(apiClientProvider)),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepository(ref.watch(apiClientProvider)),
);

final pushRegistrationServiceProvider = Provider<PushRegistrationService>(
  (ref) => PushRegistrationService(ref.watch(notificationRepositoryProvider)),
);

final jobAlertRepositoryProvider = Provider<JobAlertRepository>(
  (ref) => JobAlertRepository(ref.watch(apiClientProvider)),
);

final interviewRepositoryProvider = Provider<InterviewRepository>(
  (ref) => InterviewRepository(ref.watch(apiClientProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(apiClientProvider)),
);

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(apiClientProvider)),
);

final platformExtensionsRepositoryProvider =
    Provider<PlatformExtensionsRepository>(
      (ref) => PlatformExtensionsRepository(ref.watch(apiClientProvider)),
    );
