/// Assessment of a specific skill detected or evaluated in the resume.
class SkillAssessment {
  const SkillAssessment({
    required this.name,
    required this.proficiencyScore,
    this.category = 'Technical',
    this.isMatched = true,
  });

  final String name;
  final double proficiencyScore; // 0..100
  final String category;
  final bool isMatched;

  factory SkillAssessment.fromJson(Map<String, dynamic> json) {
    return SkillAssessment(
      name: json['name']?.toString() ?? '',
      proficiencyScore: (json['proficiencyScore'] as num?)?.toDouble() ?? 0,
      category: json['category']?.toString() ?? 'Technical',
      isMatched: json['isMatched'] as bool? ?? true,
    );
  }
}

/// Strength or improvement insight returned by the AI resume analysis endpoint.
class AnalysisInsight {
  const AnalysisInsight({
    required this.title,
    required this.description,
    this.impact = 'Medium',
    this.section,
  });

  final String title;
  final String description;
  final String impact;
  final String? section;

  factory AnalysisInsight.fromJson(Map<String, dynamic> json) {
    return AnalysisInsight(
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      impact: json['impact']?.toString() ?? 'Medium',
      section: json['section']?.toString(),
    );
  }
}

/// Complete AI resume analysis response model.
class ResumeAnalysis {
  const ResumeAnalysis({
    required this.id,
    required this.resumeId,
    required this.resumeFileName,
    required this.analyzedAt,
    required this.overallAtsScore,
    required this.technicalSkillsScore,
    required this.experienceMatchScore,
    required this.formattingScore,
    required this.keywordDensityScore,
    this.matchedSkills = const [],
    this.missingKeywords = const [],
    this.strengths = const [],
    this.areasToImprove = const [],
    this.optimizationSuggestions = const [],
    this.recommendedRoles = const [],
  });

  final String id;
  final String resumeId;
  final String resumeFileName;
  final DateTime analyzedAt;
  final double overallAtsScore;
  final double technicalSkillsScore;
  final double experienceMatchScore;
  final double formattingScore;
  final double keywordDensityScore;
  final List<SkillAssessment> matchedSkills;
  final List<String> missingKeywords;
  final List<AnalysisInsight> strengths;
  final List<AnalysisInsight> areasToImprove;
  final List<String> optimizationSuggestions;
  final List<String> recommendedRoles;

  factory ResumeAnalysis.fromJson(Map<String, dynamic> json) {
    return ResumeAnalysis(
      id: json['id']?.toString() ?? '',
      resumeId: json['resumeId']?.toString() ?? '',
      resumeFileName: json['resumeFileName']?.toString() ?? '',
      analyzedAt:
          DateTime.tryParse(json['analyzedAt']?.toString() ?? '') ??
          DateTime.now(),
      overallAtsScore: (json['overallAtsScore'] as num?)?.toDouble() ?? 0,
      technicalSkillsScore:
          (json['technicalSkillsScore'] as num?)?.toDouble() ?? 0,
      experienceMatchScore:
          (json['experienceMatchScore'] as num?)?.toDouble() ?? 0,
      formattingScore: (json['formattingScore'] as num?)?.toDouble() ?? 0,
      keywordDensityScore:
          (json['keywordDensityScore'] as num?)?.toDouble() ?? 0,
      matchedSkills: (json['matchedSkills'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(SkillAssessment.fromJson)
          .toList(),
      missingKeywords: (json['missingKeywords'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      strengths: (json['strengths'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnalysisInsight.fromJson)
          .toList(),
      areasToImprove: (json['areasToImprove'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AnalysisInsight.fromJson)
          .toList(),
      optimizationSuggestions:
          (json['optimizationSuggestions'] as List<dynamic>? ?? [])
              .map((e) => e.toString())
              .toList(),
      recommendedRoles: (json['recommendedRoles'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
