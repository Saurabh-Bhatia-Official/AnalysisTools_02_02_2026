import 'dart:convert';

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
    this.jobId,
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
    this.scoreExplanation = '',
    this.summary = '',
    this.provider = '',
    this.model = '',
    this.hasScoreBreakdown = false,
  });

  final String id;
  final String resumeId;
  final String? jobId;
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
  final String scoreExplanation;
  final String summary;
  final String provider;
  final String model;
  final bool hasScoreBreakdown;

  factory ResumeAnalysis.fromJson(Map<String, dynamic> json) {
    final result = _readResult(json['result']);
    final values = {...json, ...result};
    final strengths = _insights(values['strengths']);
    final weaknesses = _insights(values['weaknesses']);
    final hasScoreBreakdown = [
      'technicalSkillsScore',
      'experienceMatchScore',
      'formattingScore',
      'keywordDensityScore',
    ].any((key) => values[key] != null);

    return ResumeAnalysis(
      id: values['id']?.toString() ?? '',
      resumeId: values['resumeId']?.toString() ?? '',
      jobId: values['jobId']?.toString(),
      resumeFileName: values['resumeFileName']?.toString() ?? '',
      analyzedAt:
          DateTime.tryParse(
            (values['analyzedAt'] ?? values['createdAt'])?.toString() ?? '',
          ) ??
          DateTime.now(),
      overallAtsScore: _number(values['overallAtsScore'] ?? values['atsScore']),
      technicalSkillsScore: _number(values['technicalSkillsScore']),
      experienceMatchScore: _number(values['experienceMatchScore']),
      formattingScore: _number(values['formattingScore']),
      keywordDensityScore: _number(values['keywordDensityScore']),
      matchedSkills: (values['matchedSkills'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(SkillAssessment.fromJson)
          .toList(),
      missingKeywords:
          (values['missingKeywords'] as List<dynamic>? ??
                  values['missingSkills'] as List<dynamic>? ??
                  [])
              .map((e) => e.toString())
              .toList(),
      strengths: strengths,
      areasToImprove: [..._insights(values['areasToImprove']), ...weaknesses],
      optimizationSuggestions:
          (values['optimizationSuggestions'] as List<dynamic>? ??
                  values['suggestions'] as List<dynamic>? ??
                  [])
              .map((e) => e.toString())
              .toList(),
      recommendedRoles: (values['recommendedRoles'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      scoreExplanation: values['scoreExplanation']?.toString() ?? '',
      summary: values['summary']?.toString() ?? '',
      provider: values['provider']?.toString() ?? '',
      model: values['model']?.toString() ?? '',
      hasScoreBreakdown: hasScoreBreakdown,
    );
  }

  static Map<String, dynamic> _readResult(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is String && value.trim().isNotEmpty) {
      final decoded = jsonDecode(value);
      if (decoded is Map<String, dynamic>) return decoded;
      throw const FormatException('Unexpected AI analysis result format.');
    }
    return const {};
  }

  static List<AnalysisInsight> _insights(dynamic value) {
    if (value is! List) return const [];
    return value.map((item) {
      if (item is Map<String, dynamic>) {
        return AnalysisInsight.fromJson(item);
      }
      final text = item.toString();
      return AnalysisInsight(title: text, description: text);
    }).toList();
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}
