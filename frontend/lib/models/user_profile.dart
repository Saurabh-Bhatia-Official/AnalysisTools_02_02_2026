/// Represents user job preferences inside [UserProfile].
class JobPreferences {
  const JobPreferences({
    this.targetRoles = const [],
    this.preferredLocations = const [],
    this.jobTypes = const [],
    this.workModes = const [],
    this.remoteOnly = false,
    this.minSalary,
    this.minCompensationLpa,
    this.maxCompensationLpa,
    this.noticePeriod,
  });

  final List<String> targetRoles;
  final List<String> preferredLocations;
  final List<String> jobTypes;
  final List<String> workModes;
  final bool remoteOnly;
  final String? minSalary;
  final double? minCompensationLpa;
  final double? maxCompensationLpa;
  final String? noticePeriod;

  factory JobPreferences.fromJson(Map<String, dynamic> json) {
    final remoteOnly = json['remoteOnly'] as bool? ?? false;
    final parsedModes = (json['workModes'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();
    if (parsedModes.isEmpty && remoteOnly) {
      parsedModes.add('Remote');
    }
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
      workModes: parsedModes,
      remoteOnly: remoteOnly,
      minSalary: json['minSalary']?.toString(),
      minCompensationLpa: (json['minCompensationLpa'] as num?)?.toDouble(),
      maxCompensationLpa: (json['maxCompensationLpa'] as num?)?.toDouble(),
      noticePeriod: json['noticePeriod']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'targetRoles': targetRoles,
    'preferredLocations': preferredLocations,
    'jobTypes': jobTypes,
    'workModes': workModes,
    'remoteOnly': remoteOnly,
    'minSalary': minSalary,
    'minCompensationLpa': minCompensationLpa,
    'maxCompensationLpa': maxCompensationLpa,
    'noticePeriod': noticePeriod,
  };

  JobPreferences copyWith({
    List<String>? targetRoles,
    List<String>? preferredLocations,
    List<String>? jobTypes,
    List<String>? workModes,
    bool? remoteOnly,
    String? minSalary,
    double? minCompensationLpa,
    double? maxCompensationLpa,
    String? noticePeriod,
  }) {
    return JobPreferences(
      targetRoles: targetRoles ?? this.targetRoles,
      preferredLocations: preferredLocations ?? this.preferredLocations,
      jobTypes: jobTypes ?? this.jobTypes,
      workModes: workModes ?? this.workModes,
      remoteOnly: remoteOnly ?? this.remoteOnly,
      minSalary: minSalary ?? this.minSalary,
      minCompensationLpa: minCompensationLpa ?? this.minCompensationLpa,
      maxCompensationLpa: maxCompensationLpa ?? this.maxCompensationLpa,
      noticePeriod: noticePeriod ?? this.noticePeriod,
    );
  }
}

/// Represents a categorized skill with proficiency and primary highlighting.
class SkillEntry {
  const SkillEntry({
    required this.name,
    this.category = 'Technical',
    this.proficiency = 'Intermediate',
    this.isPrimary = false,
  });

  final String name;
  final String category; // Technical, Domain, Soft
  final String proficiency; // Beginner, Intermediate, Advanced, Expert
  final bool isPrimary;

  factory SkillEntry.fromJson(Map<String, dynamic> json) {
    return SkillEntry(
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Technical',
      proficiency: json['proficiency']?.toString() ?? 'Intermediate',
      isPrimary: json['isPrimary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'category': category,
    'proficiency': proficiency,
    'isPrimary': isPrimary,
  };

  SkillEntry copyWith({
    String? name,
    String? category,
    String? proficiency,
    bool? isPrimary,
  }) {
    return SkillEntry(
      name: name ?? this.name,
      category: category ?? this.category,
      proficiency: proficiency ?? this.proficiency,
      isPrimary: isPrimary ?? this.isPrimary,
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
    this.employmentType = 'Full-Time',
    this.isCurrent = false,
    this.deliverables = const [],
    this.yearsOfExperience,
  });

  final String title;
  final String company;
  final String period;
  final String description;
  final String employmentType;
  final bool isCurrent;
  final List<String> deliverables;
  final double? yearsOfExperience;

  factory ExperienceItem.fromJson(Map<String, dynamic> json) {
    return ExperienceItem(
      title: json['title']?.toString() ?? '',
      company: json['company']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      employmentType: json['employmentType']?.toString() ?? 'Full-Time',
      isCurrent: json['isCurrent'] as bool? ?? false,
      deliverables: (json['deliverables'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList(),
      yearsOfExperience: (json['yearsOfExperience'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'company': company,
    'period': period,
    'description': description,
    'employmentType': employmentType,
    'isCurrent': isCurrent,
    'deliverables': deliverables,
    'yearsOfExperience': yearsOfExperience,
  };

  ExperienceItem copyWith({
    String? title,
    String? company,
    String? period,
    String? description,
    String? employmentType,
    bool? isCurrent,
    List<String>? deliverables,
    double? yearsOfExperience,
  }) {
    return ExperienceItem(
      title: title ?? this.title,
      company: company ?? this.company,
      period: period ?? this.period,
      description: description ?? this.description,
      employmentType: employmentType ?? this.employmentType,
      isCurrent: isCurrent ?? this.isCurrent,
      deliverables: deliverables ?? this.deliverables,
      yearsOfExperience: yearsOfExperience ?? this.yearsOfExperience,
    );
  }
}

/// Represents an education entry on a user's profile or resume draft.
class EducationItem {
  const EducationItem({
    required this.degree,
    required this.institution,
    required this.period,
    this.grade,
    this.fieldOfStudy = '',
    this.graduationYear,
    this.scoreType = 'CGPA',
    this.achievements = '',
  });

  final String degree;
  final String institution;
  final String period;
  final String? grade;
  final String fieldOfStudy;
  final int? graduationYear;
  final String scoreType;
  final String achievements;

  int get sortYear {
    if (graduationYear != null) return graduationYear!;
    final match = RegExp(r'(19|20)\d{2}').allMatches(period).lastOrNull;
    return match != null ? int.tryParse(match.group(0)!) ?? 0 : 0;
  }

  factory EducationItem.fromJson(Map<String, dynamic> json) {
    return EducationItem(
      degree: json['degree']?.toString() ?? '',
      institution: json['institution']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      grade: json['grade']?.toString(),
      fieldOfStudy: json['fieldOfStudy']?.toString() ?? '',
      graduationYear: (json['graduationYear'] as num?)?.toInt(),
      scoreType: json['scoreType']?.toString() ?? 'CGPA',
      achievements: json['achievements']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'degree': degree,
    'institution': institution,
    'period': period,
    'grade': grade,
    'fieldOfStudy': fieldOfStudy,
    'graduationYear': graduationYear,
    'scoreType': scoreType,
    'achievements': achievements,
  };

  EducationItem copyWith({
    String? degree,
    String? institution,
    String? period,
    String? grade,
    String? fieldOfStudy,
    int? graduationYear,
    String? scoreType,
    String? achievements,
  }) {
    return EducationItem(
      degree: degree ?? this.degree,
      institution: institution ?? this.institution,
      period: period ?? this.period,
      grade: grade ?? this.grade,
      fieldOfStudy: fieldOfStudy ?? this.fieldOfStudy,
      graduationYear: graduationYear ?? this.graduationYear,
      scoreType: scoreType ?? this.scoreType,
      achievements: achievements ?? this.achievements,
    );
  }
}

/// Client-side profile completeness breakdown across core sections.
class ProfileCompletenessItem {
  const ProfileCompletenessItem({
    required this.section,
    required this.prompt,
    required this.completed,
  });

  final String section;
  final String prompt;
  final bool completed;
}

class ProfileCompletenessReport {
  const ProfileCompletenessReport({
    required this.percentage,
    required this.personalScore,
    required this.educationScore,
    required this.skillsScore,
    required this.experienceScore,
    required this.preferencesScore,
    required this.checklist,
  });

  final int percentage;
  final double personalScore;
  final double educationScore;
  final double skillsScore;
  final double experienceScore;
  final double preferencesScore;
  final List<ProfileCompletenessItem> checklist;

  List<ProfileCompletenessItem> get incompletePrompts =>
      checklist.where((item) => !item.completed).toList();
}

/// Authenticated or local user's career portal profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = 'CANDIDATE',
    this.avatarUrl,
    this.localPhotoPath,
    this.headline,
    this.summary,
    this.phone,
    this.location,
    this.showEmail = true,
    this.showPhone = true,
    this.isAvailableForWork = true,
    this.jobPreferences = const JobPreferences(),
    this.skills = const [],
    this.detailedSkills = const [],
    this.experiences = const [],
    this.education = const [],
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? avatarUrl;
  final String? localPhotoPath;
  final String? headline;
  final String? summary;
  final String? phone;
  final String? location;
  final bool showEmail;
  final bool showPhone;
  final bool isAvailableForWork;
  final JobPreferences jobPreferences;
  final List<String> skills;
  final List<SkillEntry> detailedSkills;
  final List<ExperienceItem> experiences;
  final List<EducationItem> education;
  final DateTime? createdAt;

  List<SkillEntry> get effectiveSkills {
    if (detailedSkills.isNotEmpty) return detailedSkills;
    return skills.map((s) => SkillEntry(name: s)).toList();
  }

  List<EducationItem> get sortedEducation {
    final copy = [...education];
    copy.sort((a, b) => b.sortYear.compareTo(a.sortYear));
    return copy;
  }

  double get totalExperienceYears {
    double sum = 0;
    for (final exp in experiences) {
      if (exp.yearsOfExperience != null) {
        sum += exp.yearsOfExperience!;
      } else {
        final years = RegExp(r'(19|20)\d{2}')
            .allMatches(exp.period)
            .map((m) => int.tryParse(m.group(0)!))
            .whereType<int>()
            .toList();
        if (years.length >= 2) {
          sum += (years.last - years.first).clamp(0, 50);
        } else if (years.length == 1 && exp.isCurrent) {
          sum += (DateTime.now().year - years.first).clamp(0, 50);
        }
      }
    }
    return sum;
  }

  ProfileCompletenessReport computeCompleteness() {
    final hasName = fullName.trim().isNotEmpty;
    final hasHeadline = headline?.trim().isNotEmpty ?? false;
    final hasSummary = summary?.trim().isNotEmpty ?? false;
    final hasLocation = location?.trim().isNotEmpty ?? false;
    final hasPhone = phone?.trim().isNotEmpty ?? false;
    final personalChecks = [hasName, hasHeadline, hasSummary, hasLocation, hasPhone];
    final personalScore =
        personalChecks.where((c) => c).length / personalChecks.length;

    final hasEducation = education.isNotEmpty;
    final hasEduGrade = education.any((e) => e.grade?.trim().isNotEmpty ?? false);
    final educationScore = !hasEducation ? 0.0 : (hasEduGrade ? 1.0 : 0.7);

    final skillCount = effectiveSkills.length;
    final skillsScore = (skillCount / 5.0).clamp(0.0, 1.0);

    final experienceScore = experiences.isEmpty ? 0.0 : 1.0;

    final hasRoles = jobPreferences.targetRoles.isNotEmpty;
    final hasPrefLoc = jobPreferences.preferredLocations.isNotEmpty;
    final hasComp = jobPreferences.minCompensationLpa != null ||
        jobPreferences.noticePeriod?.isNotEmpty == true;
    final prefChecks = [hasRoles, hasPrefLoc, hasComp];
    final preferencesScore =
        prefChecks.where((c) => c).length / prefChecks.length;

    final overall = ((personalScore * 0.30 +
                educationScore * 0.20 +
                skillsScore * 0.25 +
                experienceScore * 0.15 +
                preferencesScore * 0.10) *
            100)
        .round()
        .clamp(0, 100);

    final checklist = [
      ProfileCompletenessItem(
        section: 'Personal',
        prompt: 'Add a professional headline',
        completed: hasHeadline,
      ),
      ProfileCompletenessItem(
        section: 'Personal',
        prompt: 'Write a short profile summary',
        completed: hasSummary,
      ),
      ProfileCompletenessItem(
        section: 'Personal',
        prompt: 'Add your current city/location & phone',
        completed: hasLocation && hasPhone,
      ),
      ProfileCompletenessItem(
        section: 'Education',
        prompt: 'Add at least one education record with CGPA/score',
        completed: hasEducation && hasEduGrade,
      ),
      ProfileCompletenessItem(
        section: 'Skills',
        prompt: 'Tag at least 5 technical, domain, or soft skills',
        completed: skillCount >= 5,
      ),
      ProfileCompletenessItem(
        section: 'Experience',
        prompt: 'Add work experience or internship details',
        completed: experiences.isNotEmpty,
      ),
      ProfileCompletenessItem(
        section: 'Preferences',
        prompt: 'Set target roles, expected LPA & notice period',
        completed: hasRoles && hasComp,
      ),
    ];

    return ProfileCompletenessReport(
      percentage: overall,
      personalScore: personalScore,
      educationScore: educationScore,
      skillsScore: skillsScore,
      experienceScore: experienceScore,
      preferencesScore: preferencesScore,
      checklist: checklist,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawSkills = (json['skills'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .where((e) => e.trim().isNotEmpty)
        .toList();
    final parsedDetailed = (json['detailedSkills'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(SkillEntry.fromJson)
        .toList();
    return UserProfile(
      id: json['id']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString().toUpperCase() ?? 'CANDIDATE',
      avatarUrl: json['avatarUrl']?.toString(),
      localPhotoPath: json['localPhotoPath']?.toString(),
      headline: json['headline']?.toString(),
      summary: json['summary']?.toString(),
      phone: json['phone']?.toString(),
      location: json['location']?.toString(),
      showEmail: json['showEmail'] as bool? ?? true,
      showPhone: json['showPhone'] as bool? ?? true,
      isAvailableForWork: json['isAvailableForWork'] as bool? ?? true,
      jobPreferences: json['jobPreferences'] is Map<String, dynamic>
          ? JobPreferences.fromJson(
              json['jobPreferences'] as Map<String, dynamic>,
            )
          : const JobPreferences(),
      skills: rawSkills.isNotEmpty
          ? rawSkills
          : parsedDetailed.map((s) => s.name).toList(),
      detailedSkills: parsedDetailed,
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
    'localPhotoPath': localPhotoPath,
    'headline': headline,
    'summary': summary,
    'phone': phone,
    'location': location,
    'showEmail': showEmail,
    'showPhone': showPhone,
    'isAvailableForWork': isAvailableForWork,
    'jobPreferences': jobPreferences.toJson(),
    'skills': skills.isNotEmpty
        ? skills
        : detailedSkills.map((s) => s.name).toList(),
    'detailedSkills': detailedSkills.map((s) => s.toJson()).toList(),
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
    String? localPhotoPath,
    bool clearLocalPhoto = false,
    String? headline,
    String? summary,
    String? phone,
    String? location,
    bool? showEmail,
    bool? showPhone,
    bool? isAvailableForWork,
    JobPreferences? jobPreferences,
    List<String>? skills,
    List<SkillEntry>? detailedSkills,
    List<ExperienceItem>? experiences,
    List<EducationItem>? education,
    DateTime? createdAt,
  }) {
    final nextDetailed = detailedSkills ?? this.detailedSkills;
    final nextSkills = skills ??
        (detailedSkills != null
            ? detailedSkills.map((s) => s.name).toList()
            : this.skills);
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      localPhotoPath:
          clearLocalPhoto ? null : (localPhotoPath ?? this.localPhotoPath),
      headline: headline ?? this.headline,
      summary: summary ?? this.summary,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      showEmail: showEmail ?? this.showEmail,
      showPhone: showPhone ?? this.showPhone,
      isAvailableForWork: isAvailableForWork ?? this.isAvailableForWork,
      jobPreferences: jobPreferences ?? this.jobPreferences,
      skills: nextSkills,
      detailedSkills: nextDetailed,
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
