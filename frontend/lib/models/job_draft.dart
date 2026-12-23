/// Typed request payload for creating or updating an administrator job listing.
class JobDraft {
  const JobDraft({
    required this.title,
    required this.description,
    required this.companyName,
    required this.location,
    required this.employmentType,
    this.experienceLevel,
    this.salaryMin,
    this.salaryMax,
    this.requiredSkills = const [],
    this.expiresAt,
  });

  final String title;
  final String description;
  final String companyName;
  final String location;
  final String employmentType;
  final String? experienceLevel;
  final double? salaryMin;
  final double? salaryMax;
  final List<String> requiredSkills;
  final DateTime? expiresAt;

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'companyName': companyName,
    'location': location,
    'employmentType': employmentType,
    'experienceLevel': experienceLevel,
    'salaryMin': salaryMin,
    'salaryMax': salaryMax,
    'requiredSkills': requiredSkills,
    'expiresAt': expiresAt?.toIso8601String(),
  };
}
