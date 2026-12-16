/// Represents a job listing returned by the matching/search API.
class JobListing {
  const JobListing({
    required this.id,
    required this.title,
    required this.companyName,
    this.companyLogoUrl,
    required this.location,
    required this.jobType,
    this.workMode = 'Onsite',
    this.salaryRange,
    required this.description,
    this.requiredSkills = const [],
    this.matchedSkills = const [],
    this.missingSkills = const [],
    required this.matchPercentage,
    this.postedAt,
    this.isSaved = false,
    this.isApplied = false,
    this.applicationStatus,
    this.status,
    this.experienceLevel,
    this.salaryMin,
    this.salaryMax,
  });

  final String id;
  final String title;
  final String companyName;
  final String? companyLogoUrl;
  final String location;
  final String jobType;
  final String workMode;
  final String? salaryRange;
  final String description;
  final List<String> requiredSkills;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final double matchPercentage;
  final DateTime? postedAt;
  final bool isSaved;
  final bool isApplied;
  final String? applicationStatus;
  final String? status;
  final String? experienceLevel;
  final double? salaryMin;
  final double? salaryMax;

  factory JobListing.fromJson(Map<String, dynamic> json) {
    final minimum = (json['salaryMin'] as num?)?.toDouble();
    final maximum = (json['salaryMax'] as num?)?.toDouble();
    var salaryRange = json['salaryRange']?.toString();
    if (salaryRange == null || salaryRange.isEmpty) {
      if (minimum != null && maximum != null) {
        salaryRange = '$minimum - $maximum';
      } else if (minimum != null) {
        salaryRange = 'From $minimum';
      } else if (maximum != null) {
        salaryRange = 'Up to $maximum';
      }
    }

    return JobListing(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      companyLogoUrl: json['companyLogoUrl']?.toString(),
      location: json['location']?.toString() ?? '',
      jobType:
          json['jobType']?.toString() ??
          json['employmentType']?.toString() ??
          '',
      workMode: json['workMode']?.toString() ?? 'Onsite',
      salaryRange: salaryRange,
      description: json['description']?.toString() ?? '',
      requiredSkills: _parseSkills(json['requiredSkills']),
      matchedSkills: _parseSkills(json['matchedSkills']),
      missingSkills: _parseSkills(json['missingSkills']),
      matchPercentage: (json['matchPercentage'] as num?)?.toDouble() ?? 0,
      postedAt: json['postedAt'] != null || json['createdAt'] != null
          ? DateTime.tryParse(
              (json['postedAt'] ?? json['createdAt']).toString(),
            )
          : null,
      isSaved: json['isSaved'] as bool? ?? false,
      isApplied: json['isApplied'] as bool? ?? false,
      applicationStatus: json['applicationStatus']?.toString(),
      status: json['status']?.toString(),
      experienceLevel: json['experienceLevel']?.toString(),
      salaryMin: minimum,
      salaryMax: maximum,
    );
  }

  JobListing copyWith({
    bool? isSaved,
    bool? isApplied,
    String? applicationStatus,
  }) {
    return JobListing(
      id: id,
      title: title,
      companyName: companyName,
      companyLogoUrl: companyLogoUrl,
      location: location,
      jobType: jobType,
      workMode: workMode,
      salaryRange: salaryRange,
      description: description,
      requiredSkills: requiredSkills,
      matchedSkills: matchedSkills,
      missingSkills: missingSkills,
      matchPercentage: matchPercentage,
      postedAt: postedAt,
      isSaved: isSaved ?? this.isSaved,
      isApplied: isApplied ?? this.isApplied,
      applicationStatus: applicationStatus ?? this.applicationStatus,
      status: status,
      experienceLevel: experienceLevel,
      salaryMin: salaryMin,
      salaryMax: salaryMax,
    );
  }

  static List<String> _parseSkills(dynamic value) {
    if (value is List) {
      return value.map((skill) => skill.toString()).toList();
    }
    if (value is String) {
      return value
          .split(RegExp(r'[,;|]'))
          .map((skill) => skill.trim())
          .where((skill) => skill.isNotEmpty)
          .toList();
    }
    return const [];
  }
}
