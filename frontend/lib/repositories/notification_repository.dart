import '../core/constants/api_endpoints.dart';
import '../core/services/api_client.dart';
import '../models/app_notification.dart';

class NotificationRepository {
  NotificationRepository(this._api);
  final ApiClient _api;

  Future<NotificationPage> fetch({int page = 0, int size = 20}) async {
    final data = await _api.get(
      ApiEndpoints.notifications,
      queryParameters: {'page': page, 'size': size},
    );
    if (data is Map<String, dynamic>) return NotificationPage.fromJson(data);
    throw const FormatException('Unexpected notification response.');
  }

  Future<int> unreadCount() async {
    final data = await _api.get(ApiEndpoints.notificationUnreadCount);
    if (data is Map<String, dynamic>) {
      return (data['unreadCount'] as num?)?.toInt() ?? 0;
    }
    throw const FormatException('Unexpected unread count response.');
  }

  Future<void> markRead(String id) async =>
      _api.patch(ApiEndpoints.notificationRead(id));
  Future<void> markAllRead() async =>
      _api.patch(ApiEndpoints.notificationsReadAll);
  Future<void> delete(String id) async =>
      _api.delete(ApiEndpoints.notificationById(id));
  Future<void> clear() async => _api.delete(ApiEndpoints.notifications);

}
