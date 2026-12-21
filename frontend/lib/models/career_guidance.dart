class CareerGuidanceResponse {
  const CareerGuidanceResponse({
    required this.summary,
    required this.careerPaths,
    required this.skillGaps,
    required this.recommendedSkills,
    required this.learningRoadmap,
    required this.provider,
    required this.model,
    this.targetRole,
    this.generatedAt,
  });

  final String? targetRole;
  final String summary;
  final List<CareerPathRecommendation> careerPaths;
  final List<CareerSkillGap> skillGaps;
  final List<String> recommendedSkills;
  final List<CareerRoadmapPhase> learningRoadmap;
  final String provider;
  final String model;
  final DateTime? generatedAt;

  factory CareerGuidanceResponse.fromJson(Map<String, dynamic> json) {
    return CareerGuidanceResponse(
      targetRole: json['targetRole']?.toString(),
      summary: _requiredText(json, 'summary'),
      careerPaths: _requiredObjects(
        json,
        'careerPaths',
      ).map(CareerPathRecommendation.fromJson).toList(),
      skillGaps: _requiredObjects(
        json,
        'skillGaps',
      ).map(CareerSkillGap.fromJson).toList(),
      recommendedSkills: _requiredStrings(json, 'recommendedSkills'),
      learningRoadmap: _requiredObjects(
        json,
        'learningRoadmap',
      ).map(CareerRoadmapPhase.fromJson).toList(),
      provider: _requiredText(json, 'provider'),
      model: _requiredText(json, 'model'),
      generatedAt: DateTime.tryParse(json['generatedAt']?.toString() ?? ''),
    );
  }
}

class CareerPathRecommendation {
  const CareerPathRecommendation({
    required this.title,
    required this.description,
    required this.fitScore,
    required this.nextSteps,
  });

  final String title;
  final String description;
  final double fitScore;
  final List<String> nextSteps;

  factory CareerPathRecommendation.fromJson(Map<String, dynamic> json) {
    final score = json['fitScore'];
    if (score is! num || score < 0 || score > 100) {
      throw const FormatException('Career path fit score is invalid.');
    }
    return CareerPathRecommendation(
      title: _requiredText(json, 'title'),
      description: _requiredText(json, 'description'),
      fitScore: score.toDouble(),
      nextSteps: _optionalStrings(json, 'nextSteps'),
    );
  }
}

class CareerSkillGap {
  const CareerSkillGap({
    required this.skill,
    required this.currentLevel,
    required this.targetLevel,
    required this.rationale,
    required this.recommendation,
  });

  final String skill;
  final String currentLevel;
  final String targetLevel;
  final String rationale;
  final String recommendation;

  factory CareerSkillGap.fromJson(Map<String, dynamic> json) {
    return CareerSkillGap(
      skill: _requiredText(json, 'skill'),
      currentLevel: _requiredText(json, 'currentLevel'),
      targetLevel: _requiredText(json, 'targetLevel'),
      rationale: _requiredText(json, 'rationale'),
      recommendation: _requiredText(json, 'recommendation'),
    );
  }
}

class CareerRoadmapPhase {
  const CareerRoadmapPhase({
    required this.title,
    required this.duration,
    required this.objective,
    required this.skills,
    required this.actions,
  });

  final String title;
  final String duration;
  final String objective;
  final List<String> skills;
  final List<String> actions;

  factory CareerRoadmapPhase.fromJson(Map<String, dynamic> json) {
    return CareerRoadmapPhase(
      title: _requiredText(json, 'title'),
      duration: _requiredText(json, 'duration'),
      objective: _requiredText(json, 'objective'),
      skills: _requiredStrings(json, 'skills'),
      actions: _requiredStrings(json, 'actions'),
    );
  }
}

String _requiredText(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Career guidance response is missing $field.');
  }
  return value.trim();
}

List<Map<String, dynamic>> _requiredObjects(
  Map<String, dynamic> json,
  String field,
) {
  final value = json[field];
  if (value is! List || value.any((item) => item is! Map<String, dynamic>)) {
    throw FormatException('Career guidance response has invalid $field.');
  }
  return value.cast<Map<String, dynamic>>();
}

List<String> _requiredStrings(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is! List ||
      value.any((item) => item is! String || item.trim().isEmpty)) {
    throw FormatException('Career guidance response has invalid $field.');
  }
  return value.cast<String>().map((item) => item.trim()).toList();
}

List<String> _optionalStrings(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value == null) {
    return const [];
  }
  return _requiredStrings(json, field);
}
