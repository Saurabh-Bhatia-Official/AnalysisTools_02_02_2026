/// Represents an uploaded resume document from the API or local selection.
class ResumeDocument {
  const ResumeDocument({
    required this.id,
    required this.fileName,
    required this.fileSizeBytes,
    required this.fileType,
    required this.uploadedAt,
    this.downloadUrl,
    this.latestAtsScore,
    this.status = 'Uploaded',
  });

  final String id;
  final String fileName;
  final int fileSizeBytes;
  final String fileType;
  final DateTime uploadedAt;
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
    'downloadUrl': downloadUrl,
    'latestAtsScore': latestAtsScore,
    'status': status,
  };
}
