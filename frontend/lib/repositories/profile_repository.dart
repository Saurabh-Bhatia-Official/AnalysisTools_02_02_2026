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

  Future<DashboardStats> fetchAdminDashboardStats({
    DateTime? from,
    DateTime? to,
  }) async {
    String fmt(DateTime d) =>
        '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final query = <String, dynamic>{
      if (from != null) 'from': fmt(from),
      if (to != null) 'to': fmt(to),
    };
    final data = await _api.get(
      ApiEndpoints.adminDashboardStats,
      queryParameters: query.isEmpty ? null : query,
    );
    if (data is Map<String, dynamic>) return DashboardStats.fromJson(data);
    throw const FormatException(
      'Unexpected administrator dashboard response from API.',
    );
  }
}
