import 'dart:typed_data';

import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/ai_provider_key.dart';
import '../models/resume_analysis.dart';

/// Repository for triggering AI resume analysis and retrieving results.
class AnalysisRepository {
  AnalysisRepository(this._api);

  final ApiClient _api;

  Future<ResumeAnalysis> analyzeResume(
    String resumeId, {
    required ResumeAnalysisOptions options,
    required String accessToken,
  }) async {
    final data = await _api.post(
      ApiEndpoints.analyzeResume,
      data: options.toJson(resumeId),
      authToken: accessToken,
    );
    return _parseAnalysis(data);
  }

  Future<ResumeAnalysis> fetchAnalysisById(
    String analysisId, {
    required String accessToken,
  }) async {
    final data = await _api.get(
      ApiEndpoints.analysisById(analysisId),
      authToken: accessToken,
    );
    return _parseAnalysis(data);
  }

  Future<List<ResumeAnalysis>> fetchAnalyses({
    required String accessToken,
  }) async {
    final data = await _api.get(
      ApiEndpoints.analysisHistory,
      authToken: accessToken,
    );
    if (data is List) {
      return data.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException(
            'Unexpected analysis history item from API.',
          );
        }
        return ResumeAnalysis.fromJson(item);
      }).toList();
    }
    throw const FormatException(
      'Unexpected analysis history response from API.',
    );
  }

  Future<Uint8List> downloadAnalysisPdf(
    String analysisId, {
    required String accessToken,
  }) {
    return _api.download(
      ApiEndpoints.analysisPdf(analysisId),
      authToken: accessToken,
    );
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
