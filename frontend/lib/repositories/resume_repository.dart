import 'dart:typed_data';

import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/resume_document.dart';

/// Repository for uploading, listing, replacing, downloading, and deleting
/// resumes.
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

  Future<ResumeDocument> setDefaultResume(String resumeId) async {
    final data = await _api.patch(ApiEndpoints.defaultResume(resumeId));
    if (data is Map<String, dynamic>) return ResumeDocument.fromJson(data);
    throw const FormatException('Unexpected default resume response from API.');
  }

  Future<ResumeDocument> fetchDefaultResume() async {
    final data = await _api.get(ApiEndpoints.defaultResumeCurrent);
    if (data is Map<String, dynamic>) return ResumeDocument.fromJson(data);
    throw const FormatException('Unexpected default resume response from API.');
  }

  Future<ResumeDocument> updateDefaultResume(String resumeId) async {
    final data = await _api.put(
      ApiEndpoints.defaultResumeCurrent,
      data: {'resumeId': int.tryParse(resumeId) ?? resumeId},
    );
    if (data is Map<String, dynamic>) return ResumeDocument.fromJson(data);
    throw const FormatException('Unexpected default resume response from API.');
  }

  Future<Map<String, dynamic>> previewResumeText(String resumeId) async {
    final data = await _api.get(ApiEndpoints.previewResume(resumeId));
    if (data is Map<String, dynamic>) return data;
    throw const FormatException('Unexpected resume preview response from API.');
  }

  Future<List<ResumeDocument>> fetchResumeVersions(String resumeId) async {
    final data = await _api.get(ApiEndpoints.resumeVersions(resumeId));
    return _extractList(data).map(ResumeDocument.fromJson).toList();
  }

  Future<Map<String, dynamic>> pinResumeVersion(
    String resumeId, {
    String? label,
  }) async {
    final data = await _api.post(
      ApiEndpoints.pinResume(resumeId),
      data: label == null || label.trim().isEmpty ? null : {'label': label.trim()},
    );
    if (data is Map<String, dynamic>) return data;
    throw const FormatException('Unexpected resume pin response from API.');
  }

  Future<List<Map<String, dynamic>>> fetchPinnedVersions() async {
    final data = await _api.get(ApiEndpoints.resumePins);
    if (data is! List) {
      throw const FormatException('Unexpected pinned versions response from API.');
    }
    return data.whereType<Map<String, dynamic>>().toList();
  }

  Future<Uint8List> downloadResume(String resumeId) {
    return _api.download(ApiEndpoints.downloadResume(resumeId));
  }

  List<Map<String, dynamic>> _extractList(dynamic data) {
    dynamic list;
    if (data is List) {
      list = data;
    } else if (data is Map<String, dynamic>) {
      if (data.containsKey('items')) {
        list = data['items'];
      } else if (data.containsKey('data')) {
        list = data['data'];
      } else if (data.containsKey('resumes')) {
        list = data['resumes'];
      }
    }

    if (list is! List) {
      throw const FormatException('Unexpected resume list response from API.');
    }

    final resumes = <Map<String, dynamic>>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Unexpected resume item in API response.');
      }
      resumes.add(item);
    }
    return resumes;
  }
}
