import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/resume_analysis.dart';

/// Repository for triggering AI resume analysis and retrieving results.
class AnalysisRepository {
  AnalysisRepository(this._api);

  final ApiClient _api;

  Future<ResumeAnalysis> analyzeResume(String resumeId) async {
    final data = await _api.post(ApiEndpoints.analyzeResume(resumeId));
    return _parseAnalysis(data);
  }

  Future<ResumeAnalysis> fetchAnalysisById(String analysisId) async {
    final data = await _api.get(ApiEndpoints.analysisById(analysisId));
    return _parseAnalysis(data);
  }

  Future<List<ResumeAnalysis>> fetchAnalyses() async {
    final data = await _api.get(ApiEndpoints.analysisHistory);
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(ResumeAnalysis.fromJson)
          .toList();
    }
    if (data is Map<String, dynamic>) {
      final list = data['items'] ?? data['data'] ?? data['analyses'];
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(ResumeAnalysis.fromJson)
            .toList();
      }
    }
    return const [];
  }

  ResumeAnalysis _parseAnalysis(dynamic data) {
    if (data is Map<String, dynamic>) {
      final inner = data['analysis'] is Map<String, dynamic>
          ? data['analysis'] as Map<String, dynamic>
          : data;
      return ResumeAnalysis.fromJson(inner);
    }
    throw const FormatException('Unexpected analysis response from API.');
  }
}
