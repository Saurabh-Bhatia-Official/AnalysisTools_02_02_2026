import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/progress_snapshot.dart';

/// Repository for historical analysis, job matching, and application progress tracking.
class ProgressRepository {
  ProgressRepository(this._api);

  final ApiClient _api;

  Future<ProgressSnapshot> fetchProgressOverview() async {
    final data = await _api.get(ApiEndpoints.progressOverview);
    if (data is Map<String, dynamic>) {
      final inner = data['progress'] is Map<String, dynamic>
          ? data['progress'] as Map<String, dynamic>
          : data;
      return ProgressSnapshot.fromJson(inner);
    }
    throw const FormatException('Unexpected progress response from API.');
  }
}
