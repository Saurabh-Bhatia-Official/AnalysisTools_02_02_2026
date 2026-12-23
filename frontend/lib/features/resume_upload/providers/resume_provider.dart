import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/utils/file_validator.dart';
import '../../../models/resume_document.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

/// Represents a locally staged file selected via drag-and-drop or file picker.
class SelectedResumeFile {
  const SelectedResumeFile({
    required this.fileName,
    required this.sizeBytes,
    required this.extension,
    this.filePath,
    this.bytes,
  });

  final String fileName;
  final int sizeBytes;
  final String extension;
  final String? filePath;
  final Uint8List? bytes;
}

/// UI state for resume selection, validation, and multipart upload progress.
class ResumeUploadState {
  const ResumeUploadState({
    this.selectedFile,
    this.validationError,
    this.uploadError,
    this.isUploading = false,
    this.uploadProgress = 0,
    this.lastUploadedResume,
    this.replacingResumeId,
  });

  final SelectedResumeFile? selectedFile;
  final String? validationError;
  final String? uploadError;
  final bool isUploading;
  final double uploadProgress;
  final ResumeDocument? lastUploadedResume;
  final String? replacingResumeId;

  ResumeUploadState copyWith({
    SelectedResumeFile? selectedFile,
    bool clearSelectedFile = false,
    String? validationError,
    bool clearValidationError = false,
    String? uploadError,
    bool clearUploadError = false,
    bool? isUploading,
    double? uploadProgress,
    ResumeDocument? lastUploadedResume,
    bool clearLastUploaded = false,
    String? replacingResumeId,
    bool clearReplacingId = false,
  }) {
    return ResumeUploadState(
      selectedFile:
          clearSelectedFile ? null : (selectedFile ?? this.selectedFile),
      validationError: clearValidationError
          ? null
          : (validationError ?? this.validationError),
      uploadError:
          clearUploadError ? null : (uploadError ?? this.uploadError),
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      lastUploadedResume: clearLastUploaded
          ? null
          : (lastUploadedResume ?? this.lastUploadedResume),
      replacingResumeId: clearReplacingId
          ? null
          : (replacingResumeId ?? this.replacingResumeId),
    );
  }
}

/// Manages the list of uploaded resumes fetched from the API.
class ResumesNotifier extends AsyncNotifier<List<ResumeDocument>> {
  @override
  Future<List<ResumeDocument>> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const [];
    }
    return ref.read(resumeRepositoryProvider).fetchResumes();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return const [];
      }
      return ref.read(resumeRepositoryProvider).fetchResumes();
    });
  }

  void upsertLocal(ResumeDocument doc) {
    final current = List<ResumeDocument>.from(state.value ?? const []);
    final idx = current.indexWhere((r) => r.id == doc.id);
    if (idx >= 0) {
      current[idx] = doc;
    } else {
      current.insert(0, doc);
    }
    state = AsyncValue.data(current);
  }

  Future<String?> deleteResume(String resumeId) async {
    try {
      await ref.read(resumeRepositoryProvider).deleteResume(resumeId);
      final current = List<ResumeDocument>.from(state.value ?? const [])
        ..removeWhere((r) => r.id == resumeId);
      state = AsyncValue.data(current);
      ref.invalidate(dashboardStatsProvider);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> setDefaultResume(String resumeId) async {
    try {
      final updated = await ref.read(resumeRepositoryProvider).setDefaultResume(resumeId);
      final current = List<ResumeDocument>.from(state.value ?? const []);
      state = AsyncValue.data(current.map((resume) => resume.id == updated.id
          ? updated
          : ResumeDocument(
              id: resume.id,
              fileName: resume.fileName,
              fileSizeBytes: resume.fileSizeBytes,
              fileType: resume.fileType,
              uploadedAt: resume.uploadedAt,
              versionNumber: resume.versionNumber,
              isDefault: false,
              supersedesResumeId: resume.supersedesResumeId,
              downloadUrl: resume.downloadUrl,
              latestAtsScore: resume.latestAtsScore,
              status: resume.status,
            )).toList());
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (error) {
      return error.toString();
    }
  }
}

final resumesProvider =
    AsyncNotifierProvider<ResumesNotifier, List<ResumeDocument>>(
      ResumesNotifier.new,
    );

/// Manages local file validation, removal, replacement, and API upload progress.
class ResumeUploadNotifier extends Notifier<ResumeUploadState> {
  @override
  ResumeUploadState build() => const ResumeUploadState();

  void selectFile({
    required String fileName,
    required int sizeBytes,
    String? filePath,
    Uint8List? bytes,
  }) {
    final result = FileValidator.validateResumeFile(
      fileName: fileName,
      sizeBytes: sizeBytes,
    );
    if (!result.isValid) {
      state = state.copyWith(
        clearSelectedFile: true,
        validationError: result.errorMessage,
        clearUploadError: true,
        uploadProgress: 0,
      );
      return;
    }

    state = state.copyWith(
      selectedFile: SelectedResumeFile(
        fileName: fileName,
        sizeBytes: sizeBytes,
        extension: result.extension,
        filePath: filePath,
        bytes: bytes,
      ),
      clearValidationError: true,
      clearUploadError: true,
      clearLastUploaded: true,
      uploadProgress: 0,
    );
  }

  void setReplacingResumeId(String? resumeId) {
    if (resumeId == null) {
      state = state.copyWith(clearReplacingId: true);
    } else {
      state = state.copyWith(replacingResumeId: resumeId);
    }
  }

  void removeSelectedFile() {
    state = state.copyWith(
      clearSelectedFile: true,
      clearValidationError: true,
      clearUploadError: true,
      clearReplacingId: true,
      uploadProgress: 0,
    );
  }

  Future<ResumeDocument?> uploadSelectedFile() async {
    final file = state.selectedFile;
    if (file == null) return null;

    state = state.copyWith(
      isUploading: true,
      uploadProgress: 0,
      clearUploadError: true,
    );

    try {
      final repo = ref.read(resumeRepositoryProvider);
      final replacingId = state.replacingResumeId;
      final uploaded = replacingId != null
          ? await repo.replaceResume(
              resumeId: replacingId,
              fileName: file.fileName,
              filePath: file.filePath,
              bytes: file.bytes,
              onProgress: (sent, total) {
                if (total > 0) {
                  state = state.copyWith(uploadProgress: sent / total);
                }
              },
            )
          : await repo.uploadResume(
              fileName: file.fileName,
              filePath: file.filePath,
              bytes: file.bytes,
              onProgress: (sent, total) {
                if (total > 0) {
                  state = state.copyWith(uploadProgress: sent / total);
                }
              },
            );

      ref.read(resumesProvider.notifier).upsertLocal(uploaded);
      ref.invalidate(dashboardStatsProvider);
      state = state.copyWith(
        isUploading: false,
        uploadProgress: 1.0,
        lastUploadedResume: uploaded,
        clearReplacingId: true,
      );
      return uploaded;
    } on ApiException catch (e) {
      state = state.copyWith(
        isUploading: false,
        uploadError: e.message,
        uploadProgress: 0,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isUploading: false,
        uploadError: e.toString(),
        uploadProgress: 0,
      );
      return null;
    }
  }
}

final resumeUploadProvider =
    NotifierProvider<ResumeUploadNotifier, ResumeUploadState>(
      ResumeUploadNotifier.new,
    );
