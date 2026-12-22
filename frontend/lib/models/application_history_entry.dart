class ApplicationHistoryEntry {
  const ApplicationHistoryEntry({
    required this.id,
    required this.applicationId,
    required this.newStatus,
    required this.changedAt,
    this.previousStatus,
    this.changedByName,
    this.changedByRole,
    this.resumeVersionId,
    this.resumeUploadedAt,
  });

  final String id;
  final String applicationId;
  final String? previousStatus;
  final String newStatus;
  final String? changedByName;
  final String? changedByRole;
  final DateTime? changedAt;
  final String? resumeVersionId;
  final DateTime? resumeUploadedAt;

  factory ApplicationHistoryEntry.fromJson(Map<String, dynamic> json) {
    final newStatus = json['newStatus']?.toString();
    if (newStatus == null || newStatus.isEmpty) {
      throw const FormatException('Application history is missing newStatus.');
    }

    return ApplicationHistoryEntry(
      id: json['id']?.toString() ?? '',
      applicationId: json['applicationId']?.toString() ?? '',
      previousStatus: json['previousStatus']?.toString(),
      newStatus: newStatus,
      changedByName: json['changedByName']?.toString(),
      changedByRole: json['changedByRole']?.toString(),
      changedAt: json['changedAt'] == null
          ? null
          : DateTime.tryParse(json['changedAt'].toString()),
      resumeVersionId: json['resumeVersionId']?.toString(),
      resumeUploadedAt: json['resumeUploadedAt'] == null
          ? null
          : DateTime.tryParse(json['resumeUploadedAt'].toString()),
    );
  }
}
