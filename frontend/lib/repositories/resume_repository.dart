import 'dart:typed_data';
import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/resume_document.dart';

/// Repository for uploading, listing, replacing, and deleting resumes.
class ResumeRepository {
  ResumeRepository(this._api);

  final ApiClient _api;

  Future<List<ResumeDocument>> fetchResumes() async {
    final data = await _api.get(ApiEndpoints.resumes);
    final items = _extractList(data);
    return items.map(ResumeDocument.fromJson).toList();
  }

  Future<ResumeDocument> uploadResume({
    required String fileName,
    String? filePath,
    Uint8List? bytes,
    void Function(int sent, int total)? onProgress,
  }) async {
    final data = await _api.uploadMultipart(
      ApiEndpoints.uploadResume,
      fileName: fileName,
      filePath: filePath,
      bytes: bytes,
      onSendProgress: onProgress,
    );
    if (data is Map<String, dynamic>) {
      final inner = data['resume'] is Map<String, dynamic>
          ? data['resume'] as Map<String, dynamic>
          : data;
      return ResumeDocument.fromJson(inner);
    }
    throw const FormatException('Unexpected upload response from API.');
  }

  Future<ResumeDocument> replaceResume({
    required String resumeId,
    required String fileName,
    String? filePath,
    Uint8List? bytes,
    void Function(int sent, int total)? onProgress,
  }) async {
    final data = await _api.uploadMultipart(
      ApiEndpoints.replaceResume(resumeId),
      fileName: fileName,
      filePath: filePath,
      bytes: bytes,
      onSendProgress: onProgress,
    );
    if (data is Map<String, dynamic>) {
      final inner = data['resume'] is Map<String, dynamic>
          ? data['resume'] as Map<String, dynamic>
          : data;
      return ResumeDocument.fromJson(inner);
    }
    throw const FormatException('Unexpected replace response from API.');
  }

  Future<void> deleteResume(String resumeId) async {
    await _api.delete(ApiEndpoints.resumeById(resumeId));
  }

  List<Map<String, dynamic>> _extractList(dynamic data) {
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    if (data is Map<String, dynamic>) {
      final list = data['items'] ?? data['data'] ?? data['resumes'];
      if (list is List) {
        return list.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }
}
