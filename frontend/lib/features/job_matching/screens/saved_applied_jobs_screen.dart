import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_application.dart';
import '../providers/jobs_provider.dart';
import '../widgets/job_card.dart';

/// Shared screen for viewing either Applied Jobs or Saved Jobs from the sidebar.
class SavedAppliedJobsScreen extends ConsumerWidget {
  const SavedAppliedJobsScreen({super.key, required this.showApplied});

  final bool showApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return showApplied
        ? const _AppliedApplicationsContent()
        : const _SavedJobsContent();
  }
}

class _AppliedApplicationsContent extends ConsumerWidget {
  const _AppliedApplicationsContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applicationsAsync = ref.watch(myApplicationsProvider);
    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Applied Jobs',
            subtitle: 'Track status changes and manage your applications.',
            trailing: FilledButton.icon(
              onPressed: () => context.go(AppRoutes.jobs),
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Browse Matching Jobs'),
            ),
          ),
          const SizedBox(height: 20),
          applicationsAsync.when(
            loading: () =>
                const LoadingStateView(message: 'Loading applied jobs...'),
            error: (error, _) => ErrorStateView(
              message: error.toString(),
              onRetry: () => ref.invalidate(myApplicationsProvider),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (applications) {
              if (applications.isEmpty) {
                return EmptyStateView(
                  icon: Icons.fact_check_outlined,
                  title: 'No Applied Jobs Yet',
                  message: 'Jobs you apply to will appear here with their status history.',
                  actionLabel: 'Explore Matching Jobs',
                  onAction: () => context.go(AppRoutes.jobs),
                );
              }
              return Column(
                children: [
                  for (final application in applications) ...[
                    _ApplicationCard(application: application),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ApplicationCard extends ConsumerStatefulWidget {
  const _ApplicationCard({required this.application});

  final JobApplication application;

  @override
  ConsumerState<_ApplicationCard> createState() => _ApplicationCardState();
}

class _ApplicationCardState extends ConsumerState<_ApplicationCard> {
  bool _isWithdrawing = false;

  bool get _canWithdraw {
    final status = widget.application.status.toUpperCase();
    return status != 'WITHDRAWN' &&
        status != 'ACCEPTED' &&
        status != 'REJECTED';
  }

  Future<void> _withdraw() async {
    if (_isWithdrawing) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw application?'),
        content: Text(
          'Your application for ${widget.application.job.title} will be marked as withdrawn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Application'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm Withdrawal'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isWithdrawing = true);
    final error = await ref
        .read(matchingJobsProvider.notifier)
        .withdrawApplication(widget.application.id);
    if (!mounted) return;
    setState(() => _isWithdrawing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Application withdrawn successfully.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final application = widget.application;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(child: Icon(Icons.business_center_outlined)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        application.job.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(application.job.companyName),
                    ],
                  ),
                ),
                Chip(label: Text(_prettyStatus(application.status))),
              ],
            ),
            if (application.appliedAt != null) ...[
              const SizedBox(height: 10),
              Text(
                'Applied ${Formatters.dateTime(application.appliedAt!.toLocal())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.push(
                    AppRoutes.applicationHistory(application.id),
                    extra: application,
                  ),
                  icon: const Icon(Icons.history_rounded, size: 18),
                  label: const Text('Application History'),
                ),
                if (_canWithdraw)
                  FilledButton.tonalIcon(
                    onPressed: _isWithdrawing ? null : _withdraw,
                    icon: _isWithdrawing
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cancel_outlined, size: 18),
                    label: Text(
                      _isWithdrawing
                          ? 'Withdrawing...'
                          : 'Withdraw Application',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _prettyStatus(String status) => status
      .toLowerCase()
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

class _SavedJobsContent extends ConsumerWidget {
  const _SavedJobsContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(savedJobsProvider);
    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Saved Jobs',
            subtitle: 'Review jobs bookmarked for future applications.',
            trailing: FilledButton.icon(
              onPressed: () => context.go(AppRoutes.jobs),
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Browse Matching Jobs'),
            ),
          ),
          const SizedBox(height: 20),
          jobsAsync.when(
            loading: () =>
                const LoadingStateView(message: 'Loading saved jobs...'),
            error: (error, _) => ErrorStateView(
              message: error.toString(),
              onRetry: () => ref.invalidate(savedJobsProvider),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (jobs) {
              if (jobs.isEmpty) {
                return EmptyStateView(
                  icon: Icons.bookmark_outline_rounded,
                  title: 'No Saved Jobs Yet',
                  message: 'Bookmark roles in Matching Jobs to keep track of opportunities you want to revisit.',
                  actionLabel: 'Explore Matching Jobs',
                  onAction: () => context.go(AppRoutes.jobs),
                );
              }
              return Column(
                children: [
                  for (final job in jobs) ...[
                    JobCard(
                      job: job,
                      onViewDetails: () =>
                          context.push(AppRoutes.jobDetails, extra: job),
                      onApply: () async {
                        final error = await ref
                            .read(matchingJobsProvider.notifier)
                            .apply(job.id);
                        if (context.mounted && error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(error)));
                        }
                      },
                      onToggleSave: () async {
                        final error = await ref
                            .read(matchingJobsProvider.notifier)
                            .toggleSave(job.id, currentlySaved: job.isSaved);
                        if (context.mounted && error != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(error)));
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
