/// Dashboard summary statistics returned from the backend API.
class DashboardStats {
  const DashboardStats({
    this.totalResumes = 0,
    this.appliedJobs = 0,
    this.savedJobs = 0,
    this.latestAtsScore,
    this.averageMatchScore,
  });

  final int totalResumes;
  final int appliedJobs;
  final int savedJobs;
  final double? latestAtsScore;
  final double? averageMatchScore;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalResumes: (json['totalResumes'] as num?)?.toInt() ?? 0,
      appliedJobs: (json['appliedJobs'] as num?)?.toInt() ?? 0,
      savedJobs: (json['savedJobs'] as num?)?.toInt() ?? 0,
      latestAtsScore: (json['latestAtsScore'] as num?)?.toDouble(),
      averageMatchScore: (json['averageMatchScore'] as num?)?.toDouble(),
    );
  }
}
