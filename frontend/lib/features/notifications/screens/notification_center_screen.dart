import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/app_card.dart';
import '../../../models/app_notification.dart';
import '../../job_matching/providers/jobs_provider.dart';
import '../providers/notifications_provider.dart';
import '../../../repositories/repositories_provider.dart';

class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key});

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  bool _isEnablingPush = false;
  String? _pushStatusMessage;
  bool _pushError = false;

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

  Future<void> _enablePush(BuildContext context) async {
    setState(() {
      _isEnablingPush = true;
      _pushStatusMessage = null;
      _pushError = false;
    });
    try {
      await ref.read(pushRegistrationServiceProvider).registerCurrentDevice();
      ref.invalidate(registeredDevicesProvider);
      if (mounted) {
        setState(() {
          _pushStatusMessage = 'Push notifications enabled for this device.';
          _pushError = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _pushStatusMessage = error.toString().replaceFirst(
            'Bad state: ',
            '',
          );
          _pushError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isEnablingPush = false);
      }
    }
  }

  Future<void> _removeDevice(BuildContext context, String id) async {
    try {
      await ref.read(notificationRepositoryProvider).unregisterDevice(id);
      ref.invalidate(registeredDevicesProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationCenterProvider);
    final unread = ref.watch(unreadNotificationCountProvider).value ?? 0;
    final devices = ref.watch(registeredDevicesProvider);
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
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Push notifications',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            'Receive instant alerts for status updates and matching jobs.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isEnablingPush
                          ? null
                          : () => _enablePush(context),
                      icon: _isEnablingPush
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.notifications_active_outlined,
                              size: 18,
                            ),
                      label: const Text('Enable this device'),
                    ),
                  ],
                ),
                if (_pushStatusMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _pushStatusMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _pushError
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                devices.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, _) => Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Registered push devices could not be loaded.',
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(registeredDevicesProvider),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                  data: (items) => items.isEmpty
                      ? const Text(
                          'No push devices registered yet. In-app notifications remain active.',
                          style: TextStyle(fontSize: 12),
                        )
                      : Wrap(
                          spacing: 8,
                          children: [
                            for (final device in items)
                              Chip(
                                label: Text(
                                  device['platform']?.toString() ?? 'Device',
                                ),
                                deleteIcon: const Icon(Icons.close, size: 16),
                                onDeleted: () => _removeDevice(
                                  context,
                                  device['id'].toString(),
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ),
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
