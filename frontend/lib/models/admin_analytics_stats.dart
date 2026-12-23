class AdminAnalyticsStats {
  const AdminAnalyticsStats({
    required this.totalUsers,
    required this.totalCandidates,
    required this.totalJobs,
    required this.publishedJobs,
    required this.totalApplications,
    required this.pendingApplications,
    required this.shortlistedApplications,
    required this.acceptedApplications,
    required this.rejectedApplications,
    this.totalRecruiters,
    this.totalCompanies,
  });

  final int totalUsers;
  final int totalCandidates;
  final int totalJobs;
  final int publishedJobs;
  final int totalApplications;
  final int pendingApplications;
  final int shortlistedApplications;
  final int acceptedApplications;
  final int rejectedApplications;
  final int? totalRecruiters;
  final int? totalCompanies;

  factory AdminAnalyticsStats.fromJson(Map<String, dynamic> json) {
    return AdminAnalyticsStats(
      totalUsers: _requiredCount(json, 'totalUsers'),
      totalCandidates: _requiredCount(json, 'totalCandidates'),
      totalJobs: _requiredCount(json, 'totalJobs'),
      publishedJobs: _requiredCount(json, 'publishedJobs'),
      totalApplications: _requiredCount(json, 'totalApplications'),
      pendingApplications: _requiredCount(json, 'pendingApplications'),
      shortlistedApplications: _requiredCount(json, 'shortlistedApplications'),
      acceptedApplications: _requiredCount(json, 'acceptedApplications'),
      rejectedApplications: _requiredCount(json, 'rejectedApplications'),
      totalRecruiters: _optionalCount(json, 'totalRecruiters'),
      totalCompanies: _optionalCount(json, 'totalCompanies'),
    );
  }

  static int _requiredCount(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is num && value >= 0) return value.toInt();
    throw FormatException('Admin dashboard response is missing $key.');
  }

  static int? _optionalCount(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is num && value >= 0) return value.toInt();
    throw FormatException('Admin dashboard response has invalid $key.');
  }
}
