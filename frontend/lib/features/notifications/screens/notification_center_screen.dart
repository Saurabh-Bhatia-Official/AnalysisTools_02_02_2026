import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../models/app_notification.dart';
import '../../job_matching/providers/jobs_provider.dart';
import '../providers/notifications_provider.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  Future<void> _open(
    BuildContext context,
    AppNotification item,
  ) async {
    try {
      if (!item.isRead) {
        await ref.read(notificationCenterProvider.notifier).markRead(item.id);
      }
      if (!context.mounted) return;
      final id = item.relatedEntityId;
      if (id == null || id.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This notification has no linked item.'),
          ),
        );
      } else if (item.relatedEntityType == 'APPLICATION' &&
          item.type == 'APPLICATION_STATUS') {
        ref.invalidate(applicationHistoryProvider(id));
        ref.invalidate(myApplicationsProvider);
        context.push(AppRoutes.applicationHistory(id));
      } else if (item.relatedEntityType == 'JOB' && item.type == 'JOB_ALERT') {
        final job = await ref.read(jobDetailsProvider(id).future);
        if (!context.mounted) return;
        context.push(AppRoutes.jobDetails, extra: job);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The linked item is unavailable.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear notifications?'),
        content: const Text('This removes all notifications from your center.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref.read(notificationCenterProvider.notifier).clear();
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationCenterProvider);
    final unread = ref.watch(unreadNotificationCountProvider).value ?? 0;
    return RefreshIndicator(
      onRefresh: () => ref.read(notificationCenterProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Notifications',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Text('$unread unread'),
                  ],
                ),
              ),
              if (unread > 0)
                TextButton.icon(
                  onPressed: () async {
                    try {
                      await ref
                          .read(notificationCenterProvider.notifier)
                          .markAllRead();
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.done_all),
                  label: const Text('Mark all read'),
                ),
              IconButton(
                tooltip: 'Clear all',
                onPressed: () => _clear(context),
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),
          state.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Center(
              child: Column(
                children: [
                  Text('Could not load notifications: $error'),
                  TextButton(
                    onPressed: () => ref.invalidate(notificationCenterProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (page) {
              if (page.items.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(48),
                  child: Column(
                    children: [
                      Icon(Icons.notifications_none, size: 44),
                      SizedBox(height: 8),
                      Text('You’re all caught up'),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  for (final item in page.items)
                    Card(
                      color: item.isRead
                          ? null
                          : Theme.of(context).colorScheme.primaryContainer
                                .withValues(alpha: .28),
                      child: ListTile(
                        leading: Icon(
                          item.type == 'JOB_ALERT'
                              ? Icons.work_outline
                              : Icons.fact_check_outlined,
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: item.isRead
                                ? FontWeight.normal
                                : FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${item.message}${item.createdAt == null ? '' : '\n${item.createdAt!.toLocal()}'}',
                        ),
                        isThreeLine: true,
                        onTap: () => _open(context, item),
                        trailing: IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.close),
                          onPressed: () async {
                            try {
                              await ref
                                  .read(notificationCenterProvider.notifier)
                                  .delete(item.id);
                            } catch (error) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error.toString())),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ),
                  if (page.hasNext)
                    TextButton(
                      onPressed: () => ref
                          .read(notificationCenterProvider.notifier)
                          .loadMore(),
                      child: const Text('Load more'),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
