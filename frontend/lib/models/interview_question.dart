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
    final id = json['id']?.toString().trim() ?? '';
    final question = json['question']?.toString().trim() ?? '';
    if (id.isEmpty || question.isEmpty) {
      throw const FormatException(
        'Interview question is missing required fields.',
      );
    }

    final rawCategory = json['category']?.toString().toLowerCase() ?? '';
    final category = switch (rawCategory) {
      'technical' => InterviewQuestionCategory.technical,
      'hr' => InterviewQuestionCategory.hr,
      'rolebased' ||
      'role_based' ||
      'role-based' => InterviewQuestionCategory.roleBased,
      'top' => InterviewQuestionCategory.top,
      _ => throw const FormatException(
        'Interview question has an invalid category.',
      ),
    };
    final rawKeyPoints = json['keyPoints'];
    if (rawKeyPoints != null && rawKeyPoints is! List) {
      throw const FormatException('Interview question key points are invalid.');
    }

    return InterviewQuestion(
      id: id,
      category: category,
      question: question,
      role: (json['role'] ?? json['jobTitle'])?.toString(),
      difficulty: json['difficulty']?.toString() ?? 'Intermediate',
      keyPoints: (rawKeyPoints as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sampleApproach: json['sampleApproach']?.toString(),
    );
  }
}
