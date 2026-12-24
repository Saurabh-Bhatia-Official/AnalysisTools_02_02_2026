import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/sample_jobs.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../models/job_listing.dart';
import '../../authentication/providers/auth_provider.dart';
import '../providers/jobs_provider.dart';

class JobDetailsScreen extends ConsumerStatefulWidget {
  const JobDetailsScreen({super.key, required this.job});

  final JobListing? job;

  @override
  ConsumerState<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends ConsumerState<JobDetailsScreen> {
  bool _isApplying = false;
  bool _isSaving = false;
  bool? _savedOverride;
  late bool _isApplied;

  @override
  void initState() {
    super.initState();
    _isApplied = widget.job?.isApplied ?? false;
  }

  Future<void> _apply(JobListing job) async {
    setState(() => _isApplying = true);
    final error = await ref.read(matchingJobsProvider.notifier).apply(job.id);
    if (!mounted) return;
    setState(() {
      _isApplying = false;
      _isApplied = error == null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Application submitted for ${job.title}.'),
      ),
    );
  }

  Future<void> _toggleSave(JobListing job) async {
    final wasSaved = _savedOverride ?? job.isSaved;
    setState(() => _isSaving = true);
    final error = await ref
        .read(matchingJobsProvider.notifier)
        .toggleSave(job.id, currentlySaved: wasSaved);
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      if (error == null) _savedOverride = !wasSaved;
    });
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final initialJob = widget.job;
    final padding = Responsive.pagePadding(context);
    if (initialJob == null) {
      return SingleChildScrollView(
        padding: padding,
        child: EmptyStateView(
          icon: Icons.work_outline_rounded,
          title: 'Job Details Unavailable',
          message: 'Open a job from recommendations to view its details.',
          actionLabel: 'Back to Recommended Jobs',
          onAction: () => context.go(AppRoutes.jobs),
        ),
      );
    }

    return ref
        .watch(jobDetailsProvider(initialJob.id))
        .when(
          loading: () =>
              _buildJobDetails(context, initialJob, padding, isLoading: true),
          error: (error, _) => _buildJobDetails(
            context,
            initialJob,
            padding,
            detailsError: error.toString(),
          ),
          data: (job) => _buildJobDetails(context, job, padding),
        );
  }

  Widget _buildJobDetails(
    BuildContext context,
    JobListing job,
    EdgeInsets padding, {
    bool isLoading = false,
    String? detailsError,
  }) {
    final isSaved = _savedOverride ?? job.isSaved;
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isLoading) const LinearProgressIndicator(),
          if (detailsError != null)
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text('Unable to refresh job details: $detailsError'),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(jobDetailsProvider(job.id)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.jobs);
              }
            },
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Recommended Jobs'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _FlowStep(label: 'Job Details', number: '4', active: true),
              const _FlowConnector(),
              const _FlowStep(label: 'Optional Analysis', number: '5'),
              const _FlowConnector(),
              const _FlowStep(label: 'Apply', number: '6'),
            ],
          ),
          const SizedBox(height: 24),
          AppCard(
            padding: const EdgeInsets.all(24),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 620;
                final roleDetails = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${job.companyName} • ${job.location}',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _MetaChip(label: job.jobType),
                        _MetaChip(label: job.workMode),
                        if (job.experienceLevel?.isNotEmpty ?? false)
                          _MetaChip(label: job.experienceLevel!),
                        if (job.salaryRange?.isNotEmpty ?? false)
                          _MetaChip(label: job.salaryRange!),
                        if (job.postedAt != null)
                          _MetaChip(
                            label: 'Posted ${Formatters.shortDate(job.postedAt!)}',
                          ),
                      ],
                    ),
                  ],
                );
                final match = _MatchBadge(percentage: job.matchPercentage);
                if (compact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [roleDetails, const SizedBox(height: 16), match],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: roleDetails),
                    const SizedBox(width: 20),
                    match,
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns = constraints.maxWidth >= 860;
              final descriptionCard = AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Job Description',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      job.description.isEmpty
                          ? 'No description was provided for this role.'
                          : job.description,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (job.eligibility != null &&
                        job.eligibility!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Eligibility Highlights',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        job.eligibility!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              );
              final skillsCard = Column(
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Requirements',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        if (job.requiredSkills.isEmpty)
                          Text(
                            'No specific skills were listed.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final skill in job.requiredSkills)
                                Chip(label: Text(skill)),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (job.missingSkills.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Skills to Highlight',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final skill in job.missingSkills)
                                Chip(
                                  backgroundColor: AppColors.warningSurface,
                                  labelStyle: const TextStyle(
                                    color: AppColors.warning,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                  label: Text(skill),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );

              if (!twoColumns) {
                return Column(
                  children: [
                    descriptionCard,
                    const SizedBox(height: 14),
                    skillsCard,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: descriptionCard),
                  const SizedBox(width: 16),
                  Expanded(flex: 4, child: skillsCard),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          _CompanyOverviewCard(
            job: job,
            onViewOpening: (opening) =>
                context.push(AppRoutes.jobDetails, extra: opening),
          ),
          const SizedBox(height: 18),
          if (ref.watch(authProvider).value?.isAuthenticated != true) ...[
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(
                    Icons.workspace_premium_outlined,
                    color: AppColors.primaryGreen,
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unlock Live Submission & Server-Side AI Analysis',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Sign in to submit live applications, run cloud ATS resume scoring, and receive real-time status alerts.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () => context.go(AppRoutes.auth),
                    child: const Text('Sign In / Upgrade'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose how to continue',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Resume analysis is optional. Apply directly, or review your resume before applying.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _isApplying || _isApplied || job.isApplied
                          ? null
                          : () => _apply(job),
                      icon: _isApplying
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : Icon(
                              _isApplied || job.isApplied
                                  ? Icons.check_rounded
                                  : Icons.send_rounded,
                              size: 18,
                            ),
                      label: Text(
                        _isApplied || job.isApplied
                            ? 'Applied'
                            : _isApplying
                            ? 'Applying...'
                            : 'Apply Directly',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : () => _toggleSave(job),
                      icon: Icon(
                        isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_outline_rounded,
                        size: 18,
                      ),
                      label: Text(isSaved ? 'Saved' : 'Save Job'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push(AppRoutes.analysis, extra: job),
                      icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      label: const Text('Analyze Resume (Optional)'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyOverviewCard extends StatelessWidget {
  const _CompanyOverviewCard({
    required this.job,
    required this.onViewOpening,
  });

  final JobListing job;
  final ValueChanged<JobListing> onViewOpening;

  @override
  Widget build(BuildContext context) {
    final industry = job.companyIndustry ?? 'Technology & Digital Services';
    final hq = job.companyHeadquarters ?? job.location;
    final summary = job.companySummary ??
        '${job.companyName} is hiring for ${job.workMode.toLowerCase()} and ${job.jobType.toLowerCase()} roles in $hq.';
    final companyOpenings = SampleJobs.listings
        .where(
          (item) =>
              item.id != job.id &&
              item.companyName.toLowerCase() == job.companyName.toLowerCase(),
        )
        .toList();

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.business_outlined,
                color: AppColors.primaryGreen,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Company & Recruiter Overview — ${job.companyName}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MetaChip(label: 'Industry: $industry'),
              _MetaChip(label: 'HQ: $hq'),
            ],
          ),
          const SizedBox(height: 10),
          Text(summary, style: Theme.of(context).textTheme.bodyMedium),
          if (companyOpenings.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Other Openings at ${job.companyName}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final opening in companyOpenings)
                  ActionChip(
                    label: Text('${opening.title} (${opening.location})'),
                    onPressed: () => onViewOpening(opening),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowStep extends StatelessWidget {
  const _FlowStep({
    required this.label,
    required this.number,
    this.active = false,
  });

  final String label;
  final String number;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: active ? AppColors.primaryGreen : AppColors.border,
          foregroundColor: active ? AppColors.white : AppColors.secondaryText,
          child: Text(number),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: active ? AppColors.primaryGreen : AppColors.secondaryText,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _FlowConnector extends StatelessWidget {
  const _FlowConnector();

  @override
  Widget build(BuildContext context) {
    return const Expanded(
      child: Padding(
        padding: EdgeInsets.only(bottom: 20),
        child: Divider(
          color: AppColors.borderStrong,
          thickness: 2,
          indent: 12,
          endIndent: 12,
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(label));
  }
}

class _MatchBadge extends StatelessWidget {
  const _MatchBadge({required this.percentage});

  final double percentage;

  @override
  Widget build(BuildContext context) {
    final highMatch = percentage >= 75;
    final midMatch = percentage >= 50;
    final color = highMatch
        ? AppColors.primaryGreen
        : midMatch
        ? AppColors.warning
        : AppColors.secondaryText;
    final surface = highMatch
        ? AppColors.lightGreen
        : midMatch
        ? AppColors.warningSurface
        : AppColors.surfaceSubtle;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '${percentage.round()}%',
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            'Profile match',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
