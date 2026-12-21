import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_routes.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../providers/jobs_provider.dart';
import '../widgets/job_card.dart';

/// Shared screen for viewing either Applied Jobs or Saved Jobs from the sidebar.
class SavedAppliedJobsScreen extends ConsumerWidget {
  const SavedAppliedJobsScreen({super.key, required this.showApplied});

  final bool showApplied;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final jobsAsync = ref.watch(
      showApplied ? appliedJobsProvider : savedJobsProvider,
    );

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: showApplied ? 'Applied Jobs' : 'Saved Jobs',
            subtitle: showApplied
                ? 'Track roles you have submitted applications to.'
                : 'Review jobs bookmarked for future applications.',
            trailing: FilledButton.icon(
              onPressed: () => context.go(AppRoutes.jobs),
              icon: const Icon(Icons.search_rounded, size: 18),
              label: const Text('Browse Matching Jobs'),
            ),
          ),
          const SizedBox(height: 20),
          jobsAsync.when(
            loading: () => LoadingStateView(
              message: showApplied
                  ? 'Loading applied jobs...'
                  : 'Loading saved jobs...',
            ),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () => ref.invalidate(
                showApplied ? appliedJobsProvider : savedJobsProvider,
              ),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (jobs) {
              if (jobs.isEmpty) {
                return EmptyStateView(
                  icon: showApplied
                      ? Icons.fact_check_outlined
                      : Icons.bookmark_outline_rounded,
                  title: showApplied
                      ? 'No Applied Jobs Yet'
                      : 'No Saved Jobs Yet',
                  message: showApplied
                      ? 'Jobs you apply to from the Matching Jobs portal will appear here with real-time status updates.'
                      : 'Bookmark roles in Matching Jobs to keep track of opportunities you want to revisit.',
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
                        final err = await ref
                            .read(matchingJobsProvider.notifier)
                            .apply(job.id);
                        if (context.mounted && err != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
                        }
                      },
                      onToggleSave: () async {
                        final err = await ref
                            .read(matchingJobsProvider.notifier)
                            .toggleSave(job.id, currentlySaved: job.isSaved);
                        if (context.mounted && err != null) {
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(err)));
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
