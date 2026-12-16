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
    final id = json['id']?.toString().trim() ?? '';
    final questionPrompt = json['questionPrompt']?.toString().trim() ?? '';
    final userAnswer = json['userAnswer']?.toString().trim() ?? '';
    final feedback = json['feedback']?.toString().trim() ?? '';
    final clarityScore = json['clarityScore'];
    final relevanceScore = json['relevanceScore'];
    final rawSuggestions = json['suggestions'];
    final submittedAt = DateTime.tryParse(
      json['submittedAt']?.toString() ?? '',
    );
    if (id.isEmpty ||
        questionPrompt.isEmpty ||
        userAnswer.isEmpty ||
        feedback.isEmpty ||
        clarityScore is! num ||
        relevanceScore is! num ||
        clarityScore < 0 ||
        clarityScore > 100 ||
        relevanceScore < 0 ||
        relevanceScore > 100 ||
        (rawSuggestions != null && rawSuggestions is! List) ||
        submittedAt == null) {
      throw const FormatException(
        'Interview evaluation is missing required fields.',
      );
    }

    return MockInterviewFeedback(
      id: id,
      questionPrompt: questionPrompt,
      userAnswer: userAnswer,
      clarityScore: clarityScore.toDouble(),
      relevanceScore: relevanceScore.toDouble(),
      feedback: feedback,
      suggestions: (rawSuggestions as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      submittedAt: submittedAt,
    );
  }
}
