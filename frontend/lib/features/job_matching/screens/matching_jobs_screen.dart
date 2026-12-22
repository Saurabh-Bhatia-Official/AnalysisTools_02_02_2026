import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../authentication/providers/auth_provider.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/job_listing.dart';
import '../providers/jobs_provider.dart';
import '../widgets/job_card.dart';

/// Module 5: Job search and matching dashboard with title, location, and skill filters.
class MatchingJobsScreen extends ConsumerStatefulWidget {
  const MatchingJobsScreen({super.key});

  @override
  ConsumerState<MatchingJobsScreen> createState() => _MatchingJobsScreenState();
}

class _MatchingJobsScreenState extends ConsumerState<MatchingJobsScreen> {
  late final TextEditingController _queryController;
  late final TextEditingController _locationController;
  final TextEditingController _skillController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final filter = ref.read(jobFilterProvider);
    _queryController = TextEditingController(text: filter.query);
    _locationController = TextEditingController(text: filter.location);
  }

  @override
  void dispose() {
    _queryController.dispose();
    _locationController.dispose();
    _skillController.dispose();
    super.dispose();
  }

  void _applyFilters() {
    final notifier = ref.read(jobFilterProvider.notifier);
    notifier.setQuery(_queryController.text);
    notifier.setLocation(_locationController.text);
    ref.read(matchingJobsProvider.notifier).search();
  }

  void _addSkillFilter() {
    final skill = _skillController.text.trim();
    if (skill.isEmpty) return;
    ref.read(jobFilterProvider.notifier).addSkill(skill);
    _skillController.clear();
    ref.read(matchingJobsProvider.notifier).search();
  }

  void _clearFilters() {
    _queryController.clear();
    _locationController.clear();
    _skillController.clear();
    ref.read(jobFilterProvider.notifier).clearAll();
    ref.read(matchingJobsProvider.notifier).search();
  }

  Future<void> _handleApply(JobListing job) async {
    final err = await ref.read(matchingJobsProvider.notifier).apply(job.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              'Application submitted for ${job.title} at ${job.companyName}.',
        ),
      ),
    );
  }

  Future<void> _handleSave(JobListing job) async {
    final err = await ref
        .read(matchingJobsProvider.notifier)
        .toggleSave(job.id, currentlySaved: job.isSaved);
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final padding = Responsive.pagePadding(context);
    final filter = ref.watch(jobFilterProvider);
    final jobsAsync = ref.watch(matchingJobsProvider);

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Find Your Next Role',
            subtitle:
                'Explore recommended, trending, and searchable opportunities.',
            trailing: Wrap(
              spacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: () => context.go(AppRoutes.savedJobs),
                  icon: const Icon(Icons.bookmark_outline_rounded, size: 18),
                  label: const Text('Saved'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.go(AppRoutes.appliedJobs),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Applied'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Filter Bar Card
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth < 760;
                    final titleField = TextField(
                      controller: _queryController,
                      onSubmitted: (_) => _applyFilters(),
                      decoration: const InputDecoration(
                        labelText: 'Job Title or Keywords',
                        hintText: 'e.g. Flutter Developer, Data Analyst',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    );
                    final locationField = TextField(
                      controller: _locationController,
                      onSubmitted: (_) => _applyFilters(),
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        hintText: 'City, State, or Remote',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                    );
                    final skillField = TextField(
                      controller: _skillController,
                      onSubmitted: (_) => _addSkillFilter(),
                      decoration: InputDecoration(
                        labelText: 'Filter by Skill',
                        hintText: 'Add skill & press Enter',
                        prefixIcon: const Icon(Icons.code_rounded),
                        suffixIcon: IconButton(
                          tooltip: 'Add skill filter',
                          onPressed: _addSkillFilter,
                          icon: const Icon(Icons.add_circle_outline_rounded),
                        ),
                      ),
                    );

                    if (compact) {
                      return Column(
                        children: [
                          titleField,
                          const SizedBox(height: 12),
                          locationField,
                          const SizedBox(height: 12),
                          skillField,
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 4, child: titleField),
                        const SizedBox(width: 12),
                        Expanded(flex: 3, child: locationField),
                        const SizedBox(width: 12),
                        Expanded(flex: 3, child: skillField),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _applyFilters,
                      icon: const Icon(Icons.filter_list_rounded, size: 18),
                      label: const Text('Search Jobs'),
                    ),
                    if (filter.query.isNotEmpty ||
                        filter.location.isNotEmpty ||
                        filter.selectedSkills.isNotEmpty)
                      TextButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear Filters'),
                      ),
                    for (final skill in filter.selectedSkills)
                      InputChip(
                        label: Text(skill),
                        onDeleted: () {
                          ref
                              .read(jobFilterProvider.notifier)
                              .removeSkill(skill);
                          ref.read(matchingJobsProvider.notifier).search();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (ref.watch(authProvider).value?.user?.role == 'CANDIDATE') ...[
            _discoverySection('Recommended for You', recommendedJobsProvider),
            const SizedBox(height: 18),
            _discoverySection('Trending Jobs', trendingJobsProvider),
            const SizedBox(height: 20),
          ],
          const SectionHeader(
            title: 'Search Jobs',
            subtitle: 'Filter published jobs by title, location, and skills.',
          ),
          const SizedBox(height: 12),

          jobsAsync.when(
            loading: () => const LoadingStateView(
              message: 'Searching matching jobs from API...',
            ),
            error: (err, _) => ErrorStateView(
              message: err.toString(),
              onRetry: () => ref.read(matchingJobsProvider.notifier).search(),
              onOpenSettings: () => context.go(AppRoutes.settings),
            ),
            data: (jobs) {
              if (jobs.isEmpty) {
                return EmptyStateView(
                  icon: Icons.work_off_outlined,
                  title: 'No Matching Jobs Available',
                  message: 'No job listings matched your current criteria or the Career Portal API returned an empty result set. Sign in, upload your resume, or adjust filters to search again.',
                  actionLabel: 'Upload Resume',
                  onAction: () => context.go(AppRoutes.uploadResume),
                  secondaryActionLabel: 'Refresh Search',
                  onSecondaryAction: () =>
                      ref.read(matchingJobsProvider.notifier).search(),
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final twoCols = constraints.maxWidth >= 960;
                  if (!twoCols) {
                    return Column(
                      children: [
                        for (final job in jobs) ...[
                          JobCard(
                            job: job,
                            onViewDetails: () =>
                                context.push(AppRoutes.jobDetails, extra: job),
                            onApply: () => _handleApply(job),
                            onToggleSave: () => _handleSave(job),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ],
                    );
                  }

                  const spacing = 16.0;
                  final cardWidth = (constraints.maxWidth - spacing) / 2;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final job in jobs)
                        SizedBox(
                          width: cardWidth,
                          child: JobCard(
                            job: job,
                            onViewDetails: () =>
                                context.push(AppRoutes.jobDetails, extra: job),
                            onApply: () => _handleApply(job),
                            onToggleSave: () => _handleSave(job),
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _discoverySection(
    String title,
    FutureProvider<List<JobListing>> provider,
  ) {
    final result = ref.watch(provider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        const SizedBox(height: 10),
        result.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => AppCard(
            child: Row(
              children: [
                Expanded(child: Text('Could not load $title: $error')),
                TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (items) => items.isEmpty
              ? const AppCard(
                  child: Text('No jobs are available in this section yet.'),
                )
              : Column(
                  children: [
                    for (final job in items.take(3)) ...[
                      JobCard(
                        job: job,
                        onViewDetails: () =>
                            context.push(AppRoutes.jobDetails, extra: job),
                        onApply: () => _handleApply(job),
                        onToggleSave: () => _handleSave(job),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
