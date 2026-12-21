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
    final data = await _api.put(ApiEndpoints.profile, data: profile.toJson());
    if (data is Map<String, dynamic>) {
      final inner = data['profile'] is Map<String, dynamic>
          ? data['profile'] as Map<String, dynamic>
          : data;
      return UserProfile.fromJson(inner);
    }
    return profile;
  }

  Future<DashboardStats> fetchDashboardStats() async {
    final data = await _api.get(ApiEndpoints.dashboardStats);
    if (data is Map<String, dynamic>) {
      final inner = data['stats'] is Map<String, dynamic>
          ? data['stats'] as Map<String, dynamic>
          : data;
      return DashboardStats.fromJson(inner);
    }
    return const DashboardStats();
  }
}
