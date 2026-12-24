import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/storage_service.dart';
import '../../../models/user_profile.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Holds the authenticated or local-only user's profile and local privacy/extras.
class ProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final session = ref.watch(authProvider).value;
    final storage = ref.read(storageServiceProvider);

    if (session == null || !session.isAuthenticated) {
      final saved = storage.getJsonMap(StorageService.localProfileKey);
      if (saved != null) {
        return UserProfile.fromJson(saved);
      }
      return null;
    }
    if (session.user?.role == 'ADMIN') {
      return session.user;
    }
    final remote = await ref.read(profileRepositoryProvider).fetchProfile();
    return _mergeLocalExtras(remote, storage);
  }

  UserProfile _mergeLocalExtras(UserProfile remote, StorageService storage) {
    final extras = storage.getJsonMap(StorageService.localProfileExtrasKey);
    if (extras == null) return remote;
    final localProfile = UserProfile.fromJson(extras);
    return remote.copyWith(
      localPhotoPath: localProfile.localPhotoPath,
      summary: (localProfile.summary?.isNotEmpty ?? false)
          ? localProfile.summary
          : remote.summary,
      showEmail: extras.containsKey('showEmail')
          ? localProfile.showEmail
          : remote.showEmail,
      showPhone: extras.containsKey('showPhone')
          ? localProfile.showPhone
          : remote.showPhone,
      isAvailableForWork: extras.containsKey('isAvailableForWork')
          ? localProfile.isAvailableForWork
          : remote.isAvailableForWork,
      detailedSkills: localProfile.detailedSkills.isNotEmpty
          ? localProfile.detailedSkills
          : remote.detailedSkills,
      experiences: localProfile.experiences.isNotEmpty
          ? localProfile.experiences
          : remote.experiences,
      education: localProfile.education.isNotEmpty
          ? localProfile.education
          : remote.education,
      jobPreferences: remote.jobPreferences.copyWith(
        workModes: localProfile.jobPreferences.workModes.isNotEmpty
            ? localProfile.jobPreferences.workModes
            : remote.jobPreferences.workModes,
        minCompensationLpa:
            localProfile.jobPreferences.minCompensationLpa ??
            remote.jobPreferences.minCompensationLpa,
        maxCompensationLpa:
            localProfile.jobPreferences.maxCompensationLpa ??
            remote.jobPreferences.maxCompensationLpa,
        noticePeriod:
            localProfile.jobPreferences.noticePeriod ??
            remote.jobPreferences.noticePeriod,
      ),
    );
  }

  Future<void> _persistLocalExtras(
    UserProfile profile,
    StorageService storage, {
    required bool isGuest,
  }) async {
    if (isGuest) {
      await storage.setJsonMap(
        StorageService.localProfileKey,
        profile.toJson(),
      );
    } else {
      await storage.setJsonMap(
        StorageService.localProfileExtrasKey,
        profile.toJson(),
      );
    }
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      final storage = ref.read(storageServiceProvider);
      if (session == null || !session.isAuthenticated) {
        final saved = storage.getJsonMap(StorageService.localProfileKey);
        if (saved != null) {
          return UserProfile.fromJson(saved);
        }
        return null;
      }
      if (session.user?.role == 'ADMIN') {
        return session.user;
      }
      final remote = await ref.read(profileRepositoryProvider).fetchProfile();
      return _mergeLocalExtras(remote, storage);
    });
  }

  Future<String?> updateProfile(UserProfile updated) async {
    final session = ref.read(authProvider).value;
    final storage = ref.read(storageServiceProvider);
    final isAuthenticated = session?.isAuthenticated == true;

    if (!isAuthenticated) {
      await _persistLocalExtras(updated, storage, isGuest: true);
      state = AsyncValue.data(updated);
      return null;
    }

    try {
      await _persistLocalExtras(updated, storage, isGuest: false);
      final saved = await ref
          .read(profileRepositoryProvider)
          .updateProfile(updated);
      state = AsyncValue.data(_mergeLocalExtras(saved, storage));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> updateLocalPrivacy({
    bool? isAvailableForWork,
    bool? showEmail,
    bool? showPhone,
  }) async {
    final current = state.value;
    if (current == null) return;
    final next = current.copyWith(
      isAvailableForWork: isAvailableForWork ?? current.isAvailableForWork,
      showEmail: showEmail ?? current.showEmail,
      showPhone: showPhone ?? current.showPhone,
    );
    final storage = ref.read(storageServiceProvider);
    final isGuest = ref.read(authProvider).value?.isAuthenticated != true;
    await _persistLocalExtras(next, storage, isGuest: isGuest);
    state = AsyncValue.data(next);
  }

  Future<void> resetLocalProfile() async {
    final storage = ref.read(storageServiceProvider);
    await storage.removeKey(StorageService.localProfileKey);
    await storage.removeKey(StorageService.localProfileExtrasKey);
    await refresh();
  }

  Future<void> clearDeviceCache() async {
    final storage = ref.read(storageServiceProvider);
    await storage.clearLocalCache();
    await refresh();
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
    this.profileAvailable = true,
    this.hidePhone = false,
    this.hideEmail = false,
    this.isSidebarCollapsed = false,
  });

  final String apiBaseUrl;
  final bool emailAlerts;
  final bool jobMatchAlerts;
  final bool weeklyDigest;
  final bool profileAvailable;
  final bool hidePhone;
  final bool hideEmail;
  final bool isSidebarCollapsed;

  AppSettingsState copyWith({
    String? apiBaseUrl,
    bool? emailAlerts,
    bool? jobMatchAlerts,
    bool? weeklyDigest,
    bool? profileAvailable,
    bool? hidePhone,
    bool? hideEmail,
    bool? isSidebarCollapsed,
  }) {
    return AppSettingsState(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      emailAlerts: emailAlerts ?? this.emailAlerts,
      jobMatchAlerts: jobMatchAlerts ?? this.jobMatchAlerts,
      weeklyDigest: weeklyDigest ?? this.weeklyDigest,
      profileAvailable: profileAvailable ?? this.profileAvailable,
      hidePhone: hidePhone ?? this.hidePhone,
      hideEmail: hideEmail ?? this.hideEmail,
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
      profileAvailable: storage.getBoolSetting(
        AppConstants.profileAvailabilityKey,
      ),
      hidePhone: storage.getBoolSetting(
        AppConstants.hidePhoneKey,
        defaultValue: false,
      ),
      hideEmail: storage.getBoolSetting(
        AppConstants.hideEmailKey,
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

  Future<void> setProfileAvailable(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.profileAvailabilityKey, value);
    state = state.copyWith(profileAvailable: value);
  }

  Future<void> setHidePhone(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.hidePhoneKey, value);
    state = state.copyWith(hidePhone: value);
  }

  Future<void> setHideEmail(bool value) async {
    await ref
        .read(storageServiceProvider)
        .setBoolSetting(AppConstants.hideEmailKey, value);
    state = state.copyWith(hideEmail: value);
  }

  Future<void> clearLocalProfileData() async {
    await ref.read(storageServiceProvider).clearProfileCache();
    state = state.copyWith(
      profileAvailable: true,
      hidePhone: false,
      hideEmail: false,
    );
  }

  void toggleSidebar() {
    state = state.copyWith(isSidebarCollapsed: !state.isSidebarCollapsed);
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );
