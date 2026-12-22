import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/job_alert.dart';

class JobAlertRepository {
  JobAlertRepository(this._api);
  final ApiClient _api;

  Future<List<JobAlert>> fetchAll() async {
    final data = await _api.get(ApiEndpoints.jobAlerts);
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(JobAlert.fromJson)
          .toList();
    }
    throw const FormatException('Unexpected job alert response.');
  }

  Future<JobAlert> create(JobAlert alert) =>
      _save(_api.post(ApiEndpoints.jobAlerts, data: alert.toJson()));
  Future<JobAlert> update(JobAlert alert) => _save(
    _api.put(ApiEndpoints.jobAlertById(alert.id), data: alert.toJson()),
  );
  Future<JobAlert> setActive(String id, bool active) => _save(
    _api.patch(ApiEndpoints.jobAlertStatus(id), data: {'active': active}),
  );
  Future<void> delete(String id) async =>
      _api.delete(ApiEndpoints.jobAlertById(id));

  Future<JobAlert> _save(Future<dynamic> response) async {
    final data = await response;
    if (data is Map<String, dynamic>) return JobAlert.fromJson(data);
    throw const FormatException('Unexpected job alert response.');
  }
}
