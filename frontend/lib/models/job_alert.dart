class JobAlert {
  const JobAlert({
    required this.id,
    required this.name,
    this.keywords,
    this.jobTitle,
    this.location,
    this.jobType,
    this.experienceLevel,
    this.skills = const [],
    required this.active,
  });

  final String id;
  final String name;
  final String? keywords;
  final String? jobTitle;
  final String? location;
  final String? jobType;
  final String? experienceLevel;
  final List<String> skills;
  final bool active;

  factory JobAlert.fromJson(Map<String, dynamic> json) => JobAlert(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    keywords: json['keywords']?.toString(),
    jobTitle: json['jobTitle']?.toString(),
    location: json['location']?.toString(),
    jobType: json['jobType']?.toString(),
    experienceLevel: json['experienceLevel']?.toString(),
    skills: (json['skills'] as List? ?? const [])
        .map((e) => e.toString())
        .toList(),
    active: json['active'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'keywords': _optional(keywords),
    'jobTitle': _optional(jobTitle),
    'location': _optional(location),
    'jobType': _optional(jobType),
    'experienceLevel': _optional(experienceLevel),
    'skills': skills,
  };

  static String? _optional(String? value) =>
      value?.trim().isEmpty == true ? null : value?.trim();
}
