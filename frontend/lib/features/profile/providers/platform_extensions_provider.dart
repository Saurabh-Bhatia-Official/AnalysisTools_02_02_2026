import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/endorsement.dart';
import '../../../models/recruiter_profile.dart';
import '../../../models/user_preferences.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

class UserPreferencesNotifier extends AsyncNotifier<UserPreferences> {
  @override
  Future<UserPreferences> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const UserPreferences();
    }
    return ref.read(platformExtensionsRepositoryProvider).fetchPreferences();
  }

  Future<void> save(UserPreferences next) async {
    final saved = await ref
        .read(platformExtensionsRepositoryProvider)
        .updatePreferences(next);
    state = AsyncValue.data(saved);
  }
}

final userPreferencesProvider =
    AsyncNotifierProvider<UserPreferencesNotifier, UserPreferences>(
      UserPreferencesNotifier.new,
    );

final myEndorsementsProvider = FutureProvider<List<Endorsement>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) return const [];
  return ref.read(platformExtensionsRepositoryProvider).fetchMyEndorsements();
});

final recruiterProfileProvider = FutureProvider<RecruiterProfile?>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'ADMIN') {
    return null;
  }
  return ref
      .read(platformExtensionsRepositoryProvider)
      .fetchMyRecruiterProfile();
});

final aiModelsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) return const [];
  return ref.read(platformExtensionsRepositoryProvider).fetchAiModels();
});

final notificationDispatchStatusProvider =
    FutureProvider<Map<String, dynamic>>((ref) {
      final session = ref.watch(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return const {'emailConfigured': false, 'pushConfigured': false};
      }
      return ref.read(notificationRepositoryProvider).fetchDispatchStatus();
    });
