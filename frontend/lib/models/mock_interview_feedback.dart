/// Evaluation returned by the AI mock interview endpoint.
class MockInterviewFeedback {
  const MockInterviewFeedback({
    required this.id,
    required this.questionPrompt,
    required this.userAnswer,
    required this.clarityScore,
    required this.relevanceScore,
    required this.feedback,
    this.suggestions = const [],
    required this.submittedAt,
  });

  final String id;
  final String questionPrompt;
  final String userAnswer;
  final double clarityScore;
  final double relevanceScore;
  final String feedback;
  final List<String> suggestions;
  final DateTime submittedAt;

  factory MockInterviewFeedback.fromJson(Map<String, dynamic> json) {
    return MockInterviewFeedback(
      id: json['id']?.toString() ?? '',
      questionPrompt: json['questionPrompt']?.toString() ?? '',
      userAnswer: json['userAnswer']?.toString() ?? '',
      clarityScore: (json['clarityScore'] as num?)?.toDouble() ?? 0,
      relevanceScore: (json['relevanceScore'] as num?)?.toDouble() ?? 0,
      feedback: json['feedback']?.toString() ?? '',
      suggestions: (json['suggestions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      submittedAt:
          DateTime.tryParse(json['submittedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
