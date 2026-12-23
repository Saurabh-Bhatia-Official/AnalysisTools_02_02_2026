import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/app_notification.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

final unreadNotificationCountProvider = FutureProvider<int>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) return 0;
  return ref.watch(notificationRepositoryProvider).unreadCount();
});

final registeredDevicesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) return const [];
  return ref.watch(notificationRepositoryProvider).fetchDevices();
});

class NotificationCenterNotifier extends AsyncNotifier<NotificationPage> {
  static const _pageSize = 20;

  @override
  Future<NotificationPage> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const NotificationPage(
        items: [],
        page: 0,
        totalElements: 0,
        totalPages: 0,
        hasNext: false,
      );
    }
    return ref.read(notificationRepositoryProvider).fetch(size: _pageSize);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(notificationRepositoryProvider).fetch(size: _pageSize),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasNext) return;
    try {
      final next = await ref
          .read(notificationRepositoryProvider)
          .fetch(page: current.page + 1, size: _pageSize);
      state = AsyncValue.data(
        NotificationPage(
          items: [...current.items, ...next.items],
          page: next.page,
          totalElements: next.totalElements,
          totalPages: next.totalPages,
          hasNext: next.hasNext,
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> markRead(String id) async {
    await ref.read(notificationRepositoryProvider).markRead(id);
    ref.invalidate(unreadNotificationCountProvider);
    await refresh();
  }

  Future<void> markAllRead() async {
    await ref.read(notificationRepositoryProvider).markAllRead();
    ref.invalidate(unreadNotificationCountProvider);
    await refresh();
  }

  Future<void> delete(String id) async {
    await ref.read(notificationRepositoryProvider).delete(id);
    ref.invalidate(unreadNotificationCountProvider);
    await refresh();
  }

  Future<void> clear() async {
    await ref.read(notificationRepositoryProvider).clear();
    ref.invalidate(unreadNotificationCountProvider);
    await refresh();
  }
}

final notificationCenterProvider =
    AsyncNotifierProvider<NotificationCenterNotifier, NotificationPage>(
      NotificationCenterNotifier.new,
    );
