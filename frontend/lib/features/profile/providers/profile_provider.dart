import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_exception.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Holds the authenticated user's profile fetched from the API.
class ProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return null;
    }
    if (session.user?.role == 'ADMIN') {
      return session.user;
    }
    return ref.read(profileRepositoryProvider).fetchProfile();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return null;
      }
      if (session.user?.role == 'ADMIN') {
        return session.user;
      }
      return ref.read(profileRepositoryProvider).fetchProfile();
    });
  }

  Future<String?> updateProfile(UserProfile updated) async {
    try {
      final saved = await ref
          .read(profileRepositoryProvider)
          .updateProfile(updated);
      state = AsyncValue.data(saved);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, UserProfile?>(
  ProfileNotifier.new,
);

/// Manages persisted portal settings (API base URL and notification toggles).
class AppSettingsState {
  const AppSettingsState({
    required this.apiBaseUrl,
    required this.emailAlerts,
    required this.jobMatchAlerts,
    required this.weeklyDigest,
    this.isSidebarCollapsed = false,
  });

  final String apiBaseUrl;
  final bool emailAlerts;
  final bool jobMatchAlerts;
  final bool weeklyDigest;
  final bool isSidebarCollapsed;

  AppSettingsState copyWith({
    String? apiBaseUrl,
    bool? emailAlerts,
    bool? jobMatchAlerts,
    bool? weeklyDigest,
    bool? isSidebarCollapsed,
  }) {
    return AppSettingsState(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      emailAlerts: emailAlerts ?? this.emailAlerts,
      jobMatchAlerts: jobMatchAlerts ?? this.jobMatchAlerts,
      weeklyDigest: weeklyDigest ?? this.weeklyDigest,
      isSidebarCollapsed: isSidebarCollapsed ?? this.isSidebarCollapsed,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  @override
  AppSettingsState build() {
    final storage = ref.watch(storageServiceProvider);
    return AppSettingsState(
      apiBaseUrl: storage.getApiBaseUrl(),
      emailAlerts: storage.getBoolSetting(AppConstants.emailAlertsKey),
      jobMatchAlerts: storage.getBoolSetting(AppConstants.jobMatchAlertsKey),
      weeklyDigest: storage.getBoolSetting(
        AppConstants.weeklyDigestKey,
        defaultValue: false,
      ),
    );
  }

  Future<void> setApiBaseUrl(String url) async {
    await ref.read(storageServiceProvider).saveApiBaseUrl(url);
    state = state.copyWith(
      apiBaseUrl: ref.read(storageServiceProvider).getApiBaseUrl(),
    );
  }

  Future<void> setEmailAlerts(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.emailAlertsKey, value);
    state = state.copyWith(emailAlerts: value);
  }

  Future<void> setJobMatchAlerts(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.jobMatchAlertsKey, value);
    state = state.copyWith(jobMatchAlerts: value);
  }

  Future<void> setWeeklyDigest(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.weeklyDigestKey, value);
    state = state.copyWith(weeklyDigest: value);
  }

  void toggleSidebar() {
    state = state.copyWith(isSidebarCollapsed: !state.isSidebarCollapsed);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );
