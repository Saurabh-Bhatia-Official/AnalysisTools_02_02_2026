import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/endorsement.dart';
import '../models/recruiter_profile.dart';
import '../models/user_preferences.dart';

/// Repository for preferences, endorsements, and recruiter profile details.
class PlatformExtensionsRepository {
  PlatformExtensionsRepository(this._api);
  final ApiClient _api;

  // Privacy & notification preferences
  Future<UserPreferences> fetchPreferences() async {
    final data = await _api.get(ApiEndpoints.preferences);
    if (data is Map<String, dynamic>) return UserPreferences.fromJson(data);
    throw const FormatException('Unexpected preferences response.');
  }

  Future<UserPreferences> updatePreferences(UserPreferences prefs) async {
    final data = await _api.put(ApiEndpoints.preferences, data: prefs.toJson());
    if (data is Map<String, dynamic>) return UserPreferences.fromJson(data);
    throw const FormatException('Unexpected preferences response.');
  }

  // Endorsements
  Future<List<Endorsement>> fetchMyEndorsements() async {
    final data = await _api.get(ApiEndpoints.myEndorsements);
    if (data is! List) {
      throw const FormatException('Unexpected endorsements response.');
    }
    return data.whereType<Map<String, dynamic>>().map(Endorsement.fromJson).toList();
  }

  Future<List<Endorsement>> fetchCandidateEndorsements(String candidateId) async {
    final data = await _api.get(ApiEndpoints.candidateEndorsements(candidateId));
    if (data is! List) {
      throw const FormatException('Unexpected endorsements response.');
    }
    return data.whereType<Map<String, dynamic>>().map(Endorsement.fromJson).toList();
  }

  Future<Endorsement> submitEndorsement({
    required String candidateId,
    required String skill,
    String? relationship,
    required String comment,
  }) async {
    final data = await _api.post(
      ApiEndpoints.endorsements,
      data: {
        'candidateId': int.tryParse(candidateId) ?? candidateId,
        'skill': skill.trim(),
        if (relationship != null && relationship.trim().isNotEmpty)
          'relationship': relationship.trim(),
        'comment': comment.trim(),
      },
    );
    if (data is Map<String, dynamic>) return Endorsement.fromJson(data);
    throw const FormatException('Unexpected endorsement response.');
  }

  Future<void> deleteEndorsement(String id) async =>
      _api.delete(ApiEndpoints.endorsementById(id));

  // Recruiter profile
  Future<RecruiterProfile> fetchMyRecruiterProfile() async {
    final data = await _api.get(ApiEndpoints.recruiterProfile);
    if (data is Map<String, dynamic>) return RecruiterProfile.fromJson(data);
    throw const FormatException('Unexpected recruiter profile response.');
  }

  Future<RecruiterProfile> updateMyRecruiterProfile(RecruiterProfile profile) async {
    final data = await _api.put(
      ApiEndpoints.recruiterProfile,
      data: profile.toUpdateJson(),
    );
    if (data is Map<String, dynamic>) return RecruiterProfile.fromJson(data);
    throw const FormatException('Unexpected recruiter profile response.');
  }

  // AI model catalog discovery
  Future<List<Map<String, dynamic>>> fetchAiModels({String? provider}) async {
    final data = await _api.get(
      ApiEndpoints.aiModels,
      queryParameters: provider == null ? null : {'provider': provider},
    );
    if (data is! List) {
      throw const FormatException('Unexpected AI model catalog response.');
    }
    return data.whereType<Map<String, dynamic>>().toList();
  }
}
