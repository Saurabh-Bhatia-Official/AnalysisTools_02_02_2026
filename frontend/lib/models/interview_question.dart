/// Categories for interview preparation questions.
enum InterviewQuestionCategory {
  top('Top Questions'),
  technical('Technical'),
  hr('HR & Behavioral'),
  roleBased('Role-Based');

  const InterviewQuestionCategory(this.label);
  final String label;

  String get apiValue => name;
}

/// Interview preparation question fetched from the backend API.
class InterviewQuestion {
  const InterviewQuestion({
    required this.id,
    required this.category,
    required this.question,
    this.role,
    this.difficulty = 'Intermediate',
    this.keyPoints = const [],
    this.sampleApproach,
  });

  final String id;
  final InterviewQuestionCategory category;
  final String question;
  final String? role;
  final String difficulty;
  final List<String> keyPoints;
  final String? sampleApproach;

  factory InterviewQuestion.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category']?.toString().toLowerCase() ?? 'top';
    final category = switch (rawCategory) {
      'technical' => InterviewQuestionCategory.technical,
      'hr' => InterviewQuestionCategory.hr,
      'rolebased' || 'role_based' || 'role-based' =>
        InterviewQuestionCategory.roleBased,
      _ => InterviewQuestionCategory.top,
    };

    return InterviewQuestion(
      id: json['id']?.toString() ?? '',
      category: category,
      question: json['question']?.toString() ?? '',
      role: json['role']?.toString(),
      difficulty: json['difficulty']?.toString() ?? 'Intermediate',
      keyPoints: (json['keyPoints'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sampleApproach: json['sampleApproach']?.toString(),
    );
  }
}
