class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.relatedEntityType,
    required this.relatedEntityId,
    required this.isRead,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final String? relatedEntityType;
  final String? relatedEntityId;
  final bool isRead;
  final DateTime? createdAt;
  final DateTime? readAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        message: json['message']?.toString() ?? '',
        type: json['type']?.toString() ?? '',
        relatedEntityType: json['relatedEntityType']?.toString(),
        relatedEntityId: json['relatedEntityId']?.toString(),
        isRead: json['read'] as bool? ?? json['readStatus'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
        readAt: DateTime.tryParse(json['readAt']?.toString() ?? ''),
      );
}

class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.page,
    required this.totalElements,
    required this.totalPages,
    required this.hasNext,
  });

  final List<AppNotification> items;
  final int page;
  final int totalElements;
  final int totalPages;
  final bool hasNext;

  factory NotificationPage.fromJson(Map<String, dynamic> json) =>
      NotificationPage(
        items: (json['items'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AppNotification.fromJson)
            .toList(),
        page: (json['page'] as num?)?.toInt() ?? 0,
        totalElements: (json['totalElements'] as num?)?.toInt() ?? 0,
        totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
        hasNext: json['hasNext'] as bool? ?? false,
      );
}
