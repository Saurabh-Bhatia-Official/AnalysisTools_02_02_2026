/// Career guidance article or checklist fetched from the backend API.
class CareerGuidanceArticle {
  const CareerGuidanceArticle({
    required this.id,
    required this.title,
    required this.category,
    required this.summary,
    this.actionSteps = const [],
    this.readTimeMinutes = 5,
  });

  final String id;
  final String title;
  final String category;
  final String summary;
  final List<String> actionSteps;
  final int readTimeMinutes;

  factory CareerGuidanceArticle.fromJson(Map<String, dynamic> json) {
    return CareerGuidanceArticle(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Career Growth',
      summary: json['summary']?.toString() ?? '',
      actionSteps: (json['actionSteps'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      readTimeMinutes: (json['readTimeMinutes'] as num?)?.toInt() ?? 5,
    );
  }
}
