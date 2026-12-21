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

  factory JobListing.fromJson(Map<String, dynamic> json) {
    return JobListing(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      companyLogoUrl: json['companyLogoUrl']?.toString(),
      location: json['location']?.toString() ?? '',
      jobType: json['jobType']?.toString() ?? '',
      workMode: json['workMode']?.toString() ?? 'Onsite',
      salaryRange: json['salaryRange']?.toString(),
      description: json['description']?.toString() ?? '',
      requiredSkills: (json['requiredSkills'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      matchedSkills: (json['matchedSkills'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      missingSkills: (json['missingSkills'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      matchPercentage: (json['matchPercentage'] as num?)?.toDouble() ?? 0,
      postedAt: json['postedAt'] != null
          ? DateTime.tryParse(json['postedAt'].toString())
          : null,
      isSaved: json['isSaved'] as bool? ?? false,
      isApplied: json['isApplied'] as bool? ?? false,
      applicationStatus: json['applicationStatus']?.toString(),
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
    );
  }
}
