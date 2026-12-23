/// Represents user job preferences inside [UserProfile].
class JobPreferences {
  const JobPreferences({
    this.targetRoles = const [],
    this.preferredLocations = const [],
    this.jobTypes = const [],
    this.remoteOnly = false,
    this.minSalary,
  });

  final List<String> targetRoles;
  final List<String> preferredLocations;
  final List<String> jobTypes;
  final bool remoteOnly;
  final String? minSalary;

  factory JobPreferences.fromJson(Map<String, dynamic> json) {
    return JobPreferences(
      targetRoles: (json['targetRoles'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      preferredLocations: (json['preferredLocations'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      jobTypes: (json['jobTypes'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      remoteOnly: json['remoteOnly'] as bool? ?? false,
      minSalary: json['minSalary']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'targetRoles': targetRoles,
    'preferredLocations': preferredLocations,
    'jobTypes': jobTypes,
    'remoteOnly': remoteOnly,
    'minSalary': minSalary,
  };

  JobPreferences copyWith({
    List<String>? targetRoles,
    List<String>? preferredLocations,
    List<String>? jobTypes,
    bool? remoteOnly,
    String? minSalary,
  }) {
    return JobPreferences(
      targetRoles: targetRoles ?? this.targetRoles,
      preferredLocations: preferredLocations ?? this.preferredLocations,
      jobTypes: jobTypes ?? this.jobTypes,
      remoteOnly: remoteOnly ?? this.remoteOnly,
      minSalary: minSalary ?? this.minSalary,
    );
  }
}

/// Represents a work experience entry on a user's profile or resume draft.
class ExperienceItem {
  const ExperienceItem({
    required this.title,
    required this.company,
    required this.period,
    this.description = '',
  });

  final String title;
  final String company;
  final String period;
  final String description;

  factory ExperienceItem.fromJson(Map<String, dynamic> json) {
    return ExperienceItem(
      title: json['title']?.toString() ?? '',
      company: json['company']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'company': company,
    'period': period,
    'description': description,
  };
}

/// Represents an education entry on a user's profile or resume draft.
class EducationItem {
  const EducationItem({
    required this.degree,
    required this.institution,
    required this.period,
    this.grade,
  });

  final String degree;
  final String institution;
  final String period;
  final String? grade;

  factory EducationItem.fromJson(Map<String, dynamic> json) {
    return EducationItem(
      degree: json['degree']?.toString() ?? '',
      institution: json['institution']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      grade: json['grade']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'degree': degree,
    'institution': institution,
    'period': period,
    'grade': grade,
  };
}

/// Authenticated user's career portal profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'CANDIDATE',
    this.avatarUrl,
    this.headline,
    this.phone,
    this.location,
    this.jobPreferences = const JobPreferences(),
    this.skills = const [],
    this.experiences = const [],
    this.education = const [],
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? headline;
  final String? phone;
  final String? location;
  final JobPreferences jobPreferences;
  final List<String> skills;
  final List<ExperienceItem> experiences;
  final List<EducationItem> education;
  final DateTime? createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString().toUpperCase() ?? 'CANDIDATE',
      avatarUrl: json['avatarUrl']?.toString(),
      headline: json['headline']?.toString(),
      phone: json['phone']?.toString(),
      location: json['location']?.toString(),
      jobPreferences: json['jobPreferences'] is Map<String, dynamic>
          ? JobPreferences.fromJson(
              json['jobPreferences'] as Map<String, dynamic>,
            )
          : const JobPreferences(),
      skills: (json['skills'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      experiences: (json['experiences'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ExperienceItem.fromJson)
          .toList(),
      education: (json['education'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(EducationItem.fromJson)
          .toList(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'role': role,
    'avatarUrl': avatarUrl,
    'headline': headline,
    'phone': phone,
    'location': location,
    'jobPreferences': jobPreferences.toJson(),
    'skills': skills,
    'experiences': experiences.map((e) => e.toJson()).toList(),
    'education': education.map((e) => e.toJson()).toList(),
    'createdAt': createdAt?.toIso8601String(),
  };

  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
    String? avatarUrl,
    String? headline,
    String? phone,
    String? location,
    JobPreferences? jobPreferences,
    List<String>? skills,
    List<ExperienceItem>? experiences,
    List<EducationItem>? education,
    DateTime? createdAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      headline: headline ?? this.headline,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      jobPreferences: jobPreferences ?? this.jobPreferences,
      skills: skills ?? this.skills,
      experiences: experiences ?? this.experiences,
      education: education ?? this.education,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  double get completionPercentage {
    final sections = [
      fullName.trim().isNotEmpty &&
          (phone?.trim().isNotEmpty ?? false) &&
          (location?.trim().isNotEmpty ?? false),
      education.isNotEmpty,
      experiences.isNotEmpty,
      skills.isNotEmpty,
      jobPreferences.targetRoles.isNotEmpty,
      headline?.trim().isNotEmpty ?? false,
    ];
    final completed = sections.where((section) => section).length;
    return completed / sections.length;
  }

  List<String> get incompleteProfileSections {
    final incomplete = <String>[];
    if (fullName.trim().isEmpty ||
        (phone?.trim().isEmpty ?? true) ||
        (location?.trim().isEmpty ?? true)) {
      incomplete.add('Personal details');
    }
    if (education.isEmpty) incomplete.add('Education');
    if (experiences.isEmpty) incomplete.add('Work experience');
    if (skills.isEmpty) incomplete.add('Skills');
    if (jobPreferences.targetRoles.isEmpty) {
      incomplete.add('Career preferences');
    }
    if (headline?.trim().isEmpty ?? true) {
      incomplete.add('Professional headline');
    }
    return incomplete;
  }
}
