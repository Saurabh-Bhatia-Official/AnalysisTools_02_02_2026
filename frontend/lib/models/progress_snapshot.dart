/// Historical resume analysis checkpoint for progress charts and history lists.
class AnalysisHistoryPoint {
  const AnalysisHistoryPoint({
    required this.id,
    required this.resumeFileName,
    required this.atsScore,
    required this.analyzedAt,
  });

  final String id;
  final String resumeFileName;
  final double atsScore;
  final DateTime analyzedAt;

  factory AnalysisHistoryPoint.fromJson(Map<String, dynamic> json) {
    return AnalysisHistoryPoint(
      id: json['id']?.toString() ?? '',
      resumeFileName: json['resumeFileName']?.toString() ?? '',
      atsScore: (json['atsScore'] as num?)?.toDouble() ?? 0,
      analyzedAt:
          DateTime.tryParse(json['analyzedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Historical job match record.
class JobMatchHistoryPoint {
  const JobMatchHistoryPoint({
    required this.id,
    required this.roleTitle,
    required this.companyName,
    required this.matchPercentage,
    required this.matchedAt,
  });

  final String id;
  final String roleTitle;
  final String companyName;
  final double matchPercentage;
  final DateTime matchedAt;

  factory JobMatchHistoryPoint.fromJson(Map<String, dynamic> json) {
    return JobMatchHistoryPoint(
      id: json['id']?.toString() ?? '',
      roleTitle: json['roleTitle']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      matchPercentage: (json['matchPercentage'] as num?)?.toDouble() ?? 0,
      matchedAt:
          DateTime.tryParse(json['matchedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Historical job application entry with current status.
class ApplicationHistoryItem {
  const ApplicationHistoryItem({
    required this.id,
    required this.jobTitle,
    required this.companyName,
    required this.status,
    required this.appliedAt,
  });

  final String id;
  final String jobTitle;
  final String companyName;
  final String status;
  final DateTime appliedAt;

  factory ApplicationHistoryItem.fromJson(Map<String, dynamic> json) {
    return ApplicationHistoryItem(
      id: json['id']?.toString() ?? '',
      jobTitle: json['jobTitle']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Submitted',
      appliedAt:
          DateTime.tryParse(json['appliedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

/// Monthly aggregated progress metric for dynamic line/bar charts.
class MonthlyProgressPoint {
  const MonthlyProgressPoint({
    required this.monthLabel,
    required this.averageAtsScore,
    required this.applicationsCount,
    required this.interviewsCount,
  });

  final String monthLabel;
  final double? averageAtsScore;
  final int applicationsCount;
  final int interviewsCount;

  factory MonthlyProgressPoint.fromJson(Map<String, dynamic> json) {
    final averageAtsScore = json['averageAtsScore'];
    if (averageAtsScore != null && averageAtsScore is! num) {
      throw const FormatException(
        'Monthly progress averageAtsScore must be a number or null.',
      );
    }

    return MonthlyProgressPoint(
      monthLabel: json['monthLabel']?.toString() ?? '',
      averageAtsScore: (averageAtsScore as num?)?.toDouble(),
      applicationsCount: (json['applicationsCount'] as num?)?.toInt() ?? 0,
      interviewsCount: (json['interviewsCount'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Career readiness indicator milestone.
class CareerMilestone {
  const CareerMilestone({
    required this.label,
    required this.progress,
    required this.detail,
  });

  final String label;
  final double progress; // 0..1
  final String detail;

  factory CareerMilestone.fromJson(Map<String, dynamic> json) {
    return CareerMilestone(
      label: json['label']?.toString() ?? '',
      progress: ((json['progress'] as num?)?.toDouble() ?? 0).clamp(0, 1),
      detail: json['detail']?.toString() ?? '',
    );
  }
}

/// Aggregated progress tracking payload returned by the backend API.
class ProgressSnapshot {
  const ProgressSnapshot({
    this.analysisHistory = const [],
    this.jobMatchingHistory = const [],
    this.applicationHistory = const [],
    this.monthlyMetrics = const [],
    this.careerMilestones = const [],
  });

  final List<AnalysisHistoryPoint> analysisHistory;
  final List<JobMatchHistoryPoint> jobMatchingHistory;
  final List<ApplicationHistoryItem> applicationHistory;
  final List<MonthlyProgressPoint> monthlyMetrics;
  final List<CareerMilestone> careerMilestones;

  bool get isEmpty =>
      analysisHistory.isEmpty &&
      jobMatchingHistory.isEmpty &&
      applicationHistory.isEmpty &&
      monthlyMetrics.isEmpty &&
      careerMilestones.isEmpty;

  factory ProgressSnapshot.fromJson(Map<String, dynamic> json) {
    return ProgressSnapshot(
      analysisHistory: (json['analysisHistory'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnalysisHistoryPoint.fromJson)
          .toList(),
      jobMatchingHistory: (json['jobMatchingHistory'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(JobMatchHistoryPoint.fromJson)
          .toList(),
      applicationHistory: (json['applicationHistory'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ApplicationHistoryItem.fromJson)
          .toList(),
      monthlyMetrics: (json['monthlyMetrics'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MonthlyProgressPoint.fromJson)
          .toList(),
      careerMilestones: (json['careerMilestones'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(CareerMilestone.fromJson)
          .toList(),
    );
  }
}
