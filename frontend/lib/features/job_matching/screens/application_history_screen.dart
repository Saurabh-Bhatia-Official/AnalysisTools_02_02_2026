import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_application.dart';
import '../providers/jobs_provider.dart';

class ApplicationHistoryScreen extends ConsumerWidget {
  const ApplicationHistoryScreen({
    super.key,
    required this.applicationId,
    this.application,
  });

  final String applicationId;
  final JobApplication? application;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(applicationHistoryProvider(applicationId));
    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Application History',
            subtitle: application == null
                ? 'Application #$applicationId'
                : '${application!.job.title} · ${application!.job.companyName}',
          ),
          const SizedBox(height: 20),
          historyAsync.when(
            loading: () => const LoadingStateView(
              message: 'Loading application history...',
            ),
            error: (error, _) => ErrorStateView(
              message: error.toString(),
              onRetry: () =>
                  ref.invalidate(applicationHistoryProvider(applicationId)),
            ),
            data: (entries) {
              if (entries.isEmpty) {
                return const EmptyStateView(
                  icon: Icons.history_rounded,
                  title: 'No history yet',
                  message:
                      'Status changes for this application will appear here.',
                );
              }
              return Column(
                children: [
                  for (final entry in entries) ...[
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.timeline_rounded),
                        ),
                        title: Text(
                          entry.previousStatus == null
                              ? 'Application submitted · ${_status(entry.newStatus)}'
                              : '${_status(entry.previousStatus!)} → ${_status(entry.newStatus)}',
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (entry.changedAt != null)
                                Text(
                                  Formatters.dateTime(
                                    entry.changedAt!.toLocal(),
                                  ),
                                ),
                              if (entry.changedByName?.isNotEmpty == true)
                                Text(
                                  'Changed by ${entry.changedByName}'
                                  '${entry.changedByRole == null ? '' : ' · ${entry.changedByRole}'}',
                                ),
                              if (entry.resumeVersionId != null)
                                Text(
                                  'Resume version #${entry.resumeVersionId}'
                                  '${entry.resumeUploadedAt == null ? '' : ' · uploaded ${Formatters.shortDate(entry.resumeUploadedAt!.toLocal())}'}',
                                ),
                            ],
                          ),
                        ),
                        isThreeLine: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  String _status(String value) {
    return value
        .toLowerCase()
        .split('_')
        .map(
          (part) => part.isEmpty
              ? part
              : '${part[0].toUpperCase()}${part.substring(1)}',
        )
        .join(' ');
  }
}
