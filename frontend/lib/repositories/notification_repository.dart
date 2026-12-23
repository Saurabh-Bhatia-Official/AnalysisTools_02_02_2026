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

  Future<Map<String, dynamic>> registerDevice({
    required String token,
    required String platform,
  }) async {
    final data = await _api.post(ApiEndpoints.notificationDevices, data: {
      'token': token,
      'platform': platform,
    });
    if (data is Map<String, dynamic>) return data;
    throw const FormatException('Unexpected device registration response.');
  }

  Future<List<Map<String, dynamic>>> fetchDevices() async {
    final data = await _api.get(ApiEndpoints.notificationDevices);
    if (data is! List) throw const FormatException('Unexpected registered devices response.');
    return data.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> unregisterDevice(String id) async =>
      _api.delete(ApiEndpoints.notificationDevice(id));

  Future<void> unregisterDeviceByToken(String token) async => _api.post(
    ApiEndpoints.notificationDevicesUnregister,
    data: {'token': token},
  );

  Future<Map<String, dynamic>> fetchDispatchStatus() async {
    final data = await _api.get(ApiEndpoints.notificationDispatchStatus);
    if (data is Map<String, dynamic>) return data;
    throw const FormatException('Unexpected dispatch status response.');
  }
}
