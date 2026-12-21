import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/dashboard_stats.dart';
import '../models/user_profile.dart';

/// Repository for user profile management and dashboard statistics.
class ProfileRepository {
  ProfileRepository(this._api);

  final ApiClient _api;

  Future<UserProfile> fetchProfile() async {
    final data = await _api.get(ApiEndpoints.profile);
    if (data is Map<String, dynamic>) {
      final inner = data['profile'] is Map<String, dynamic>
          ? data['profile'] as Map<String, dynamic>
          : data;
      return UserProfile.fromJson(inner);
    }
    throw const FormatException('Unexpected profile response from API.');
  }

  Future<UserProfile> updateProfile(UserProfile profile) async {
    final data = await _api.put(
      ApiEndpoints.profile,
      data: {
        'fullName': profile.fullName,
        'avatarUrl': profile.avatarUrl,
        'headline': profile.headline,
        'phone': profile.phone,
        'location': profile.location,
        'jobPreferences': profile.jobPreferences.toJson(),
        'skills': profile.skills,
        'experiences': profile.experiences.map((e) => e.toJson()).toList(),
        'education': profile.education.map((e) => e.toJson()).toList(),
      },
    );
    if (data is Map<String, dynamic>) {
      final inner = data['profile'] is Map<String, dynamic>
          ? data['profile'] as Map<String, dynamic>
          : data;
      return UserProfile.fromJson(inner);
    }
    throw const FormatException('Unexpected profile response from API.');
  }

  Future<DashboardStats> fetchDashboardStats() async {
    final data = await _api.get(ApiEndpoints.dashboardStats);
    if (data is Map<String, dynamic>) {
      final inner = data['stats'] is Map<String, dynamic>
          ? data['stats'] as Map<String, dynamic>
          : data;
      return DashboardStats.fromJson(inner);
    }
    throw const FormatException('Unexpected dashboard response from API.');
  }
}
