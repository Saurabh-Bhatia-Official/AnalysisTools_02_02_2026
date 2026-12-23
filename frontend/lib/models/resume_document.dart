/// Represents an uploaded resume document from the API or local selection.
class ResumeDocument {
  const ResumeDocument({
    required this.id,
    required this.fileName,
    required this.fileSizeBytes,
    required this.fileType,
    required this.uploadedAt,
    this.versionNumber = 1,
    this.isDefault = false,
    this.supersedesResumeId,
    this.downloadUrl,
    this.latestAtsScore,
    this.status = 'Uploaded',
  });

  final String id;
  final String fileName;
  final int fileSizeBytes;
  final String fileType;
  final DateTime uploadedAt;
  final int versionNumber;
  final bool isDefault;
  final String? supersedesResumeId;
  final String? downloadUrl;
  final double? latestAtsScore;
  final String status;

  factory ResumeDocument.fromJson(Map<String, dynamic> json) {
    return ResumeDocument(
      id: json['id']?.toString() ?? '',
      fileName: json['fileName']?.toString() ?? '',
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
      fileType: json['fileType']?.toString() ?? '',
      uploadedAt:
          DateTime.tryParse(json['uploadedAt']?.toString() ?? '') ??
          DateTime.now(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      isDefault: json['defaultResume'] as bool? ?? false,
      supersedesResumeId: json['supersedesResumeId']?.toString(),
      downloadUrl: json['downloadUrl']?.toString(),
      latestAtsScore: (json['latestAtsScore'] as num?)?.toDouble(),
      status: json['status']?.toString() ?? 'Uploaded',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fileName': fileName,
    'fileSizeBytes': fileSizeBytes,
    'fileType': fileType,
    'uploadedAt': uploadedAt.toIso8601String(),
    'versionNumber': versionNumber,
    'defaultResume': isDefault,
    'supersedesResumeId': supersedesResumeId,
    'downloadUrl': downloadUrl,
    'latestAtsScore': latestAtsScore,
    'status': status,
  };
}
