/// Dashboard summary statistics returned from the backend API.
class DashboardStats {
  const DashboardStats({
    this.totalResumes = 0,
    this.appliedJobs = 0,
    this.savedJobs = 0,
    this.latestAtsScore,
    this.averageMatchScore,
    this.pendingApplications = 0,
    this.shortlistedApplications = 0,
    this.acceptedApplications = 0,
    this.rejectedApplications = 0,
    this.withdrawnApplications = 0,
    this.totalUsers = 0,
    this.activeUsers = 0,
    this.suspendedUsers = 0,
    this.totalCandidates = 0,
    this.totalAdmins = 0,
    this.totalRecruiters = 0,
    this.totalCompanies = 0,
    this.totalJobs = 0,
    this.draftJobs = 0,
    this.publishedJobs = 0,
    this.pausedJobs = 0,
    this.closedJobs = 0,
    this.activeJobs = 0,
    this.approvedJobs = 0,
    this.rejectedJobs = 0,
    this.deactivatedJobs = 0,
    this.suspendedJobs = 0,
    this.totalApplications = 0,
    this.totalAnalyses = 0,
    this.aiAssistedApplications = 0,
    this.directApplications = 0,
    this.aiAnalysisAdoptionRate = 0,
    this.filterFrom,
    this.filterTo,
    this.recentActivity = const [],
  });

  final int totalResumes;
  final int appliedJobs;
  final int savedJobs;
  final double? latestAtsScore;
  final double? averageMatchScore;
  final int pendingApplications;
  final int shortlistedApplications;
  final int acceptedApplications;
  final int rejectedApplications;
  final int withdrawnApplications;
  final int totalUsers;
  final int activeUsers;
  final int suspendedUsers;
  final int totalCandidates;
  final int totalAdmins;
  final int totalRecruiters;
  final int totalCompanies;
  final int totalJobs;
  final int draftJobs;
  final int publishedJobs;
  final int pausedJobs;
  final int closedJobs;
  final int activeJobs;
  final int approvedJobs;
  final int rejectedJobs;
  final int deactivatedJobs;
  final int suspendedJobs;
  final int totalApplications;
  final int totalAnalyses;
  final int aiAssistedApplications;
  final int directApplications;
  final double aiAnalysisAdoptionRate;
  final DateTime? filterFrom;
  final DateTime? filterTo;
  final List<DashboardActivity> recentActivity;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalResumes: (json['totalResumes'] as num?)?.toInt() ?? 0,
      appliedJobs: (json['appliedJobs'] as num?)?.toInt() ?? 0,
      savedJobs: (json['savedJobs'] as num?)?.toInt() ?? 0,
      latestAtsScore: (json['latestAtsScore'] as num?)?.toDouble(),
      averageMatchScore: (json['averageMatchScore'] as num?)?.toDouble(),
      pendingApplications: (json['pendingApplications'] as num?)?.toInt() ?? 0,
      shortlistedApplications:
          (json['shortlistedApplications'] as num?)?.toInt() ?? 0,
      acceptedApplications: (json['acceptedApplications'] as num?)?.toInt() ?? 0,
      rejectedApplications: (json['rejectedApplications'] as num?)?.toInt() ?? 0,
      withdrawnApplications:
          (json['withdrawnApplications'] as num?)?.toInt() ?? 0,
      totalUsers: (json['totalUsers'] as num?)?.toInt() ?? 0,
      activeUsers: (json['activeUsers'] as num?)?.toInt() ?? 0,
      suspendedUsers: (json['suspendedUsers'] as num?)?.toInt() ?? 0,
      totalCandidates: (json['totalCandidates'] as num?)?.toInt() ?? 0,
      totalAdmins: (json['totalAdmins'] as num?)?.toInt() ?? 0,
      totalRecruiters: (json['totalRecruiters'] as num?)?.toInt() ?? 0,
      totalCompanies: (json['totalCompanies'] as num?)?.toInt() ?? 0,
      totalJobs: (json['totalJobs'] as num?)?.toInt() ?? 0,
      draftJobs: (json['draftJobs'] as num?)?.toInt() ?? 0,
      publishedJobs: (json['publishedJobs'] as num?)?.toInt() ?? 0,
      pausedJobs: (json['pausedJobs'] as num?)?.toInt() ?? 0,
      closedJobs: (json['closedJobs'] as num?)?.toInt() ?? 0,
      activeJobs: (json['activeJobs'] as num?)?.toInt() ?? 0,
      approvedJobs: (json['approvedJobs'] as num?)?.toInt() ?? 0,
      rejectedJobs: (json['rejectedJobs'] as num?)?.toInt() ?? 0,
      deactivatedJobs: (json['deactivatedJobs'] as num?)?.toInt() ?? 0,
      suspendedJobs: (json['suspendedJobs'] as num?)?.toInt() ?? 0,
      totalApplications: (json['totalApplications'] as num?)?.toInt() ?? 0,
      totalAnalyses: (json['totalAnalyses'] as num?)?.toInt() ?? 0,
      aiAssistedApplications:
          (json['aiAssistedApplications'] as num?)?.toInt() ?? 0,
      directApplications: (json['directApplications'] as num?)?.toInt() ?? 0,
      aiAnalysisAdoptionRate:
          (json['aiAnalysisAdoptionRate'] as num?)?.toDouble() ?? 0,
      filterFrom: DateTime.tryParse(json['filterFrom']?.toString() ?? ''),
      filterTo: DateTime.tryParse(json['filterTo']?.toString() ?? ''),
      recentActivity: (json['recentActivity'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DashboardActivity.fromJson)
          .toList(),
    );
  }
}

class DashboardActivity {
  const DashboardActivity({
    required this.type,
    this.entityId,
    required this.title,
    required this.detail,
    this.occurredAt,
    this.score,
  });

  final String type;
  final String? entityId;
  final String title;
  final String detail;
  final DateTime? occurredAt;
  final double? score;

  factory DashboardActivity.fromJson(Map<String, dynamic> json) =>
      DashboardActivity(
        type: json['type']?.toString() ?? '',
        entityId: json['entityId']?.toString(),
        title: json['title']?.toString() ?? '',
        detail: json['detail']?.toString() ?? '',
        occurredAt: DateTime.tryParse(json['occurredAt']?.toString() ?? ''),
        score: (json['score'] as num?)?.toDouble(),
      );
}
