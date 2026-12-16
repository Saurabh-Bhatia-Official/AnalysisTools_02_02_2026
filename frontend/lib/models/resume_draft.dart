import 'user_profile.dart';

/// Editable resume builder draft model created from user input or saved API draft.
class ResumeDraft {
  const ResumeDraft({
    this.fullName = '',
    this.targetRole = '',
    this.email = '',
    this.phone = '',
    this.location = '',
    this.summary = '',
    this.skills = const [],
    this.experiences = const [],
    this.education = const [],
    this.projects = const [],
  });

  final String fullName;
  final String targetRole;
  final String email;
  final String phone;
  final String location;
  final String summary;
  final List<String> skills;
  final List<ExperienceItem> experiences;
  final List<EducationItem> education;
  final List<ResumeProject> projects;

  bool get isEmpty =>
      fullName.trim().isEmpty &&
      targetRole.trim().isEmpty &&
      email.trim().isEmpty &&
      phone.trim().isEmpty &&
      location.trim().isEmpty &&
      summary.trim().isEmpty &&
      skills.isEmpty &&
      experiences.isEmpty &&
      education.isEmpty &&
      projects.isEmpty;

  factory ResumeDraft.fromJson(Map<String, dynamic> json) {
    return ResumeDraft(
      fullName: json['fullName']?.toString() ?? '',
      targetRole: json['targetRole']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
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
      projects: (json['projects'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ResumeProject.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'targetRole': targetRole,
    'email': email,
    'phone': phone,
    'location': location,
    'summary': summary,
    'skills': skills,
    'experiences': experiences.map((e) => e.toJson()).toList(),
    'education': education.map((e) => e.toJson()).toList(),
    'projects': projects.map((project) => project.toJson()).toList(),
  };

  ResumeDraft copyWith({
    String? fullName,
    String? targetRole,
    String? email,
    String? phone,
    String? location,
    String? summary,
    List<String>? skills,
    List<ExperienceItem>? experiences,
    List<EducationItem>? education,
    List<ResumeProject>? projects,
  }) {
    return ResumeDraft(
      fullName: fullName ?? this.fullName,
      targetRole: targetRole ?? this.targetRole,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      summary: summary ?? this.summary,
      skills: skills ?? this.skills,
      experiences: experiences ?? this.experiences,
      education: education ?? this.education,
      projects: projects ?? this.projects,
    );
  }
}

class ResumeProject {
  const ResumeProject({
    required this.name,
    this.role = '',
    this.period = '',
    this.description = '',
    this.technologies = const [],
  });

  final String name;
  final String role;
  final String period;
  final String description;
  final List<String> technologies;

  factory ResumeProject.fromJson(Map<String, dynamic> json) {
    return ResumeProject(
      name: json['name']?.toString() ?? '',
      role: json['role']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      technologies: (json['technologies'] as List<dynamic>? ?? [])
          .map((item) => item.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'role': role,
    'period': period,
    'description': description,
    'technologies': technologies,
  };
}
