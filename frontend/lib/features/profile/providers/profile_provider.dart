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
    try {
      return await ref.read(profileRepositoryProvider).fetchProfile();
    } catch (_) {
      return session.user;
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return null;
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
    this.pushAlerts = false,
    this.profileDiscoverable = true,
    this.showContactDetails = false,
    this.openToWork = true,
  });

  final String apiBaseUrl;
  final bool emailAlerts;
  final bool jobMatchAlerts;
  final bool weeklyDigest;
  final bool isSidebarCollapsed;
  final bool pushAlerts;
  final bool profileDiscoverable;
  final bool showContactDetails;
  final bool openToWork;

  AppSettingsState copyWith({
    String? apiBaseUrl,
    bool? emailAlerts,
    bool? jobMatchAlerts,
    bool? weeklyDigest,
    bool? isSidebarCollapsed,
    bool? pushAlerts,
    bool? profileDiscoverable,
    bool? showContactDetails,
    bool? openToWork,
  }) {
    return AppSettingsState(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      emailAlerts: emailAlerts ?? this.emailAlerts,
      jobMatchAlerts: jobMatchAlerts ?? this.jobMatchAlerts,
      weeklyDigest: weeklyDigest ?? this.weeklyDigest,
      isSidebarCollapsed: isSidebarCollapsed ?? this.isSidebarCollapsed,
      pushAlerts: pushAlerts ?? this.pushAlerts,
      profileDiscoverable: profileDiscoverable ?? this.profileDiscoverable,
      showContactDetails: showContactDetails ?? this.showContactDetails,
      openToWork: openToWork ?? this.openToWork,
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
      pushAlerts: storage.getBoolSetting(
        AppConstants.pushAlertsKey,
        defaultValue: false,
      ),
      profileDiscoverable: storage.getBoolSetting(
        AppConstants.profileDiscoverableKey,
        defaultValue: true,
      ),
      showContactDetails: storage.getBoolSetting(
        AppConstants.showContactDetailsKey,
        defaultValue: false,
      ),
      openToWork: storage.getBoolSetting(
        AppConstants.openToWorkKey,
        defaultValue: true,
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

  Future<void> setPushAlerts(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.pushAlertsKey, value);
    state = state.copyWith(pushAlerts: value);
  }

  Future<void> setProfileDiscoverable(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.profileDiscoverableKey, value);
    state = state.copyWith(profileDiscoverable: value);
  }

  Future<void> setShowContactDetails(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.showContactDetailsKey, value);
    state = state.copyWith(showContactDetails: value);
  }

  Future<void> setOpenToWork(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.openToWorkKey, value);
    state = state.copyWith(openToWork: value);
  }

  void toggleSidebar() {
    state = state.copyWith(isSidebarCollapsed: !state.isSidebarCollapsed);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );
