import '../constants/app_constants.dart';

/// Result of validating a candidate resume file before upload.
class FileValidationResult {
  const FileValidationResult.valid({
    required this.extension,
    required this.sizeBytes,
  }) : isValid = true,
       errorMessage = null;

  const FileValidationResult.invalid(this.errorMessage)
    : isValid = false,
      extension = '',
      sizeBytes = 0;

  final bool isValid;
  final String? errorMessage;
  final String extension;
  final int sizeBytes;
}

/// Validates resume file extensions (PDF, DOC, DOCX) and max file size (5 MB).
abstract final class FileValidator {
  static FileValidationResult validateResumeFile({
    required String fileName,
    required int sizeBytes,
  }) {
    final trimmed = fileName.trim();
    if (trimmed.isEmpty) {
      return const FileValidationResult.invalid('Selected file has no name.');
    }

    final dotIndex = trimmed.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == trimmed.length - 1) {
      return const FileValidationResult.invalid(
        'Unsupported file format. Please upload a PDF, DOC, or DOCX file.',
      );
    }

    final ext = trimmed.substring(dotIndex + 1).toLowerCase();
    if (!AppConstants.allowedResumeExtensions.contains(ext)) {
      return FileValidationResult.invalid(
        'Unsupported ".$ext" file. Only PDF, DOC, and DOCX files are allowed.',
      );
    }

    if (sizeBytes <= 0) {
      return const FileValidationResult.invalid(
        'The selected file appears to be empty (0 bytes).',
      );
    }

    if (sizeBytes > AppConstants.maxResumeSizeBytes) {
      return const FileValidationResult.invalid(
        'File exceeds the 5 MB maximum upload limit. Please select a smaller file.',
      );
    }

    return FileValidationResult.valid(extension: ext, sizeBytes: sizeBytes);
  }
}
