import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/animated_ats_gauge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/metric_stat_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../resume_analysis/providers/analysis_provider.dart';
import '../../resume_upload/providers/resume_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../providers/dashboard_provider.dart';
import 'admin_dashboard_screen.dart';

/// Main dashboard for job discovery, resume analysis, and application tracking.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final auth = ref.watch(authProvider).value;
    if (auth?.user?.role == 'ADMIN') return const AdminDashboardScreen();
    final statsAsync = ref.watch(dashboardStatsProvider);
    final profileAsync = ref.watch(profileProvider);
    final resumesAsync = ref.watch(resumesProvider);
    final analysisAsync = ref.watch(analysisProvider);

    final userName = profileAsync.value?.fullName ?? auth?.user?.fullName;
    final isAuthenticated = auth?.isAuthenticated ?? false;

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () async {
        await Future.wait([
          ref.read(dashboardStatsProvider.notifier).refresh(),
          ref.read(resumesProvider.notifier).refresh(),
          ref.read(analysisProvider.notifier).refreshLatest(),
        ]);
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Gradient Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22078B59),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 680;
                  final textBlock = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isAuthenticated
                              ? 'YOUR CAREER WORKSPACE'
                              : 'PREVIEW MODE • CONNECT API FOR LIVE SYNC',
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        userName != null && userName.isNotEmpty
                            ? 'Welcome back, $userName'
                            : 'Find your next opportunity',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Build your profile, discover relevant jobs, and choose whether to tailor your resume with AI.',
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                  );

                  final actions = Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: () => context.go(AppRoutes.uploadResume),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.white,
                          foregroundColor: AppColors.darkGreen,
                        ),
                        icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: const Text('Upload Resume'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.jobs),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.white,
                          side: BorderSide(
                            color: AppColors.white.withValues(alpha: 0.55),
                          ),
                        ),
                        icon: const Icon(Icons.work_outline_rounded, size: 18),
                        label: const Text('Browse Jobs'),
                      ),
                    ],
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        textBlock,
                        const SizedBox(height: 18),
                        actions,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: textBlock),
                      const SizedBox(width: 24),
                      actions,
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 24),

            _WorkflowOverview(onOpenRoute: (route) => context.go(route)),
            const SizedBox(height: 28),

            // KPI Metrics Row
            statsAsync.when(
              loading: () => const LoadingStateView(
                message: 'Loading dashboard statistics...',
              ),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () =>
                    ref.read(dashboardStatsProvider.notifier).refresh(),
                onOpenSettings: () => context.go(AppRoutes.settings),
              ),
              data: (stats) => LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 1000
                      ? 4
                      : width >= 580
                      ? 2
                      : 1;
                  const spacing = 16.0;
                  final cardWidth = (width - (columns - 1) * spacing) / columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Total Resumes',
                          value: '${stats.totalResumes}',
                          icon: Icons.description_outlined,
                          subtitle: 'Uploaded documents',
                          onTap: () => context.go(AppRoutes.myResumes),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Pending',
                          value: '${stats.pendingApplications}',
                          icon: Icons.hourglass_top_rounded,
                          accentColor: AppColors.warning,
                          subtitle: 'Awaiting review',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Shortlisted',
                          value: '${stats.shortlistedApplications}',
                          icon: Icons.star_outline_rounded,
                          accentColor: AppColors.success,
                          subtitle: 'Applications shortlisted',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Accepted',
                          value: '${stats.acceptedApplications}',
                          icon: Icons.check_circle_outline_rounded,
                          accentColor: AppColors.success,
                          subtitle: 'Offers accepted',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Rejected',
                          value: '${stats.rejectedApplications}',
                          icon: Icons.cancel_outlined,
                          accentColor: AppColors.error,
                          accentSurface: AppColors.errorSurface,
                          subtitle: 'Not selected',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Withdrawn',
                          value: '${stats.withdrawnApplications}',
                          icon: Icons.undo_rounded,
                          accentColor: AppColors.secondaryText,
                          subtitle: 'Withdrawn by you',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'AI Analyses',
                          value: '${stats.totalAnalyses}',
                          icon: Icons.auto_awesome_outlined,
                          accentColor: AppColors.info,
                          accentSurface: AppColors.infoSurface,
                          subtitle: 'Completed scans',
                          onTap: () => context.go(AppRoutes.analysis),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Applied Jobs',
                          value: '${stats.appliedJobs}',
                          icon: Icons.fact_check_outlined,
                          accentColor: AppColors.info,
                          accentSurface: AppColors.infoSurface,
                          subtitle: 'Total applications',
                          onTap: () => context.go(AppRoutes.appliedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Saved Jobs',
                          value: '${stats.savedJobs}',
                          icon: Icons.bookmark_outline_rounded,
                          accentColor: AppColors.warning,
                          accentSurface: AppColors.warningSurface,
                          subtitle: 'Bookmarked roles',
                          onTap: () => context.go(AppRoutes.savedJobs),
                        ),
                      ),
                      SizedBox(
                        width: cardWidth,
                        child: MetricStatCard(
                          label: 'Latest ATS Score',
                          value: stats.latestAtsScore != null
                              ? '${stats.latestAtsScore!.round()}%'
                              : '--',
                          icon: Icons.speed_rounded,
                          subtitle: stats.latestAtsScore != null
                              ? 'From latest AI scan'
                              : 'No analysis yet',
                          onTap: () => context.go(AppRoutes.analysis),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            statsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (stats) => AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionHeader(
                      title: 'Recent activity',
                      subtitle: 'Applications, AI resume analyses, and saved jobs.',
                    ),
                    const SizedBox(height: 8),
                    if (stats.recentActivity.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No recent activity yet. Upload a resume, save a job, or apply to see updates here.',
                        ),
                      )
                    else
                      for (final activity in stats.recentActivity.take(8))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(switch (activity.type) {
                            'ANALYSIS' => Icons.auto_awesome_outlined,
                            'SAVED_JOB' => Icons.bookmark_outline_rounded,
                            _ => Icons.work_history_outlined,
                          }),
                          title: Text(
                            activity.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            activity.occurredAt == null
                                ? activity.detail
                                : '${activity.detail} • ${Formatters.shortDate(activity.occurredAt!)}',
                          ),
                          trailing: activity.score == null
                              ? const Icon(Icons.chevron_right_rounded, size: 18)
                              : Text(
                                  '${activity.score!.round()}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                          onTap: () {
                            if (activity.type == 'APPLICATION' &&
                                activity.entityId != null &&
                                activity.entityId!.isNotEmpty) {
                              context.push(
                                AppRoutes.applicationHistory(activity.entityId!),
                              );
                            } else if (activity.type == 'ANALYSIS') {
                              context.go(AppRoutes.analysisResults);
                            } else if (activity.type == 'SAVED_JOB') {
                              context.go(AppRoutes.savedJobs);
                            }
                          },
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Quick Actions Grid
            const SectionHeader(
              title: 'Career Portal Modules',
              subtitle: 'Jump directly into any resume or interview workflow.',
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final columns = width >= 1000
                    ? 4
                    : width >= 600
                    ? 2
                    : 1;
                const spacing = 14.0;
                final cardWidth = (width - (columns - 1) * spacing) / columns;

                final quickModules = [
                  (
                    'Upload & Validate',
                    'PDF, DOC, DOCX up to 5 MB with drag & drop.',
                    Icons.cloud_upload_outlined,
                    AppRoutes.uploadResume,
                  ),
                  (
                    'AI Resume Analysis',
                    'ATS score, skills match, and keyword gaps.',
                    Icons.auto_awesome_outlined,
                    AppRoutes.analysis,
                  ),
                  (
                    'Matching Jobs',
                    'Search roles filtered by location and skills.',
                    Icons.work_outline_rounded,
                    AppRoutes.jobs,
                  ),
                  (
                    'Interview Prep',
                    'Question banks, mock AI feedback & builder.',
                    Icons.psychology_outlined,
                    AppRoutes.interviewPrep,
                  ),
                ];

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final m in quickModules)
                      SizedBox(
                        width: cardWidth,
                        child: AppCard(
                          onTap: () => context.go(m.$4),
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.lightGreen,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  m.$3,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                m.$1,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.$2,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 28),

            // Two-Column Latest Analysis + Recent Resumes
            LayoutBuilder(
              builder: (context, constraints) {
                final twoCol = constraints.maxWidth >= 900;

                final analysisCard = analysisAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Fetching latest analysis...',
                  ),
                  error: (err, _) => ErrorStateView(
                    message: err.toString(),
                    onRetry: () =>
                        ref.read(analysisProvider.notifier).refreshLatest(),
                  ),
                  data: (analysis) {
                    if (analysis == null) {
                      return EmptyStateView(
                        icon: Icons.analytics_outlined,
                        title: 'No AI Resume Analysis Yet',
                        message: 'Upload a resume and trigger AI analysis to view your ATS score, matched skills, and optimization recommendations.',
                        actionLabel: 'Upload Resume',
                        onAction: () => context.go(AppRoutes.uploadResume),
                      );
                    }
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Latest AI Resume Analysis',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    context.go(AppRoutes.analysisResults),
                                child: const Text('Full Results'),
                              ),
                            ],
                          ),
                          Text(
                            '${analysis.resumeFileName} • ${Formatters.shortDate(analysis.analyzedAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              AnimatedAtsGauge(
                                percentage: analysis.overallAtsScore,
                                size: 118,
                                strokeWidth: 11,
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _ScoreMiniBar(
                                      label: 'Technical Skills',
                                      score: analysis.technicalSkillsScore,
                                    ),
                                    const SizedBox(height: 10),
                                    _ScoreMiniBar(
                                      label: 'Experience Match',
                                      score: analysis.experienceMatchScore,
                                    ),
                                    const SizedBox(height: 10),
                                    _ScoreMiniBar(
                                      label: 'Keyword Density',
                                      score: analysis.keywordDensityScore,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );

                final resumesCard = resumesAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Loading uploaded resumes...',
                  ),
                  error: (err, _) => ErrorStateView(
                    message: err.toString(),
                    onRetry: () => ref.read(resumesProvider.notifier).refresh(),
                  ),
                  data: (resumes) {
                    if (resumes.isEmpty) {
                      return EmptyStateView(
                        icon: Icons.description_outlined,
                        title: 'No Resumes Uploaded',
                        message: 'Your uploaded PDF, DOC, and DOCX resumes will appear here once synced with the backend.',
                        actionLabel: 'Go to Upload',
                        onAction: () => context.go(AppRoutes.uploadResume),
                      );
                    }
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Recent Resumes',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    context.go(AppRoutes.myResumes),
                                child: const Text('View All'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final doc in resumes.take(4))
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.lightGreen,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.picture_as_pdf_outlined,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              title: Text(
                                doc.fileName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              subtitle: Text(
                                '${Formatters.fileSize(doc.fileSizeBytes)} • ${Formatters.shortDate(doc.uploadedAt)}',
                              ),
                              trailing: StatusBadge.fromStatus(doc.status),
                              onTap: () => context.go(AppRoutes.analysis),
                            ),
                        ],
                      ),
                    );
                  },
                );

                if (!twoCol) {
                  return Column(
                    children: [
                      analysisCard,
                      const SizedBox(height: 16),
                      resumesCard,
                    ],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: analysisCard),
                    const SizedBox(width: 20),
                    Expanded(child: resumesCard),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkflowOverview extends StatelessWidget {
  const _WorkflowOverview({required this.onOpenRoute});

  final ValueChanged<String> onOpenRoute;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Complete user flow',
          subtitle: 'From building your profile to applying for the right opportunity.',
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final workflow = _WorkflowSteps(onOpenRoute: onOpenRoute);
            final architecture = const _ArchitecturePanel();
            if (constraints.maxWidth >= 980) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: workflow),
                  const SizedBox(width: 16),
                  SizedBox(width: 268, child: architecture),
                ],
              );
            }
            return Column(
              children: [workflow, const SizedBox(height: 16), architecture],
            );
          },
        ),
        const SizedBox(height: 16),
        _DecisionFlow(onOpenRoute: onOpenRoute),
        const SizedBox(height: 14),
        const _Highlights(),
      ],
    );
  }
}

class _WorkflowSteps extends StatelessWidget {
  const _WorkflowSteps({required this.onOpenRoute});

  final ValueChanged<String> onOpenRoute;

  static const _steps = [
    (
      'Build your profile',
      'Add skills and preferences',
      Icons.person_add_alt_1_rounded,
      AppRoutes.profile,
    ),
    (
      'Find recommended jobs',
      'Matches based on your profile',
      Icons.track_changes_rounded,
      AppRoutes.jobs,
    ),
    (
      'Explore job details',
      'Review role requirements',
      Icons.work_outline_rounded,
      AppRoutes.jobs,
    ),
    (
      'Analyze your resume',
      'Optional, tailored to the role',
      Icons.auto_awesome_rounded,
      AppRoutes.analysis,
    ),
    (
      'Review your results',
      'ATS score and suggestions',
      Icons.analytics_outlined,
      AppRoutes.analysisResults,
    ),
    (
      'Apply and track',
      'Keep applications organized',
      Icons.send_rounded,
      AppRoutes.appliedJobs,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.route_rounded, color: AppColors.primaryGreen),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Your job search journey',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var index = 0; index < _steps.length; index++) ...[
                  _WorkflowStepCard(
                    number: index + 1,
                    title: _steps[index].$1,
                    description: _steps[index].$2,
                    icon: _steps[index].$3,
                    onTap: () => onOpenRoute(_steps[index].$4),
                  ),
                  if (index != _steps.length - 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: AppColors.borderStrong,
                        size: 18,
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkflowStepCard extends StatelessWidget {
  const _WorkflowStepCard({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final int number;
  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 136,
      height: 148,
      child: Material(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: AppColors.primaryGreen,
                        size: 19,
                      ),
                    ),
                    Container(
                      width: 23,
                      height: 23,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryText,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$number',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const Align(
                  alignment: Alignment.bottomRight,
                  child: Icon(
                    Icons.north_east_rounded,
                    size: 15,
                    color: AppColors.primaryGreen,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchitecturePanel extends StatelessWidget {
  const _ArchitecturePanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE5FA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_tree_outlined, color: Color(0xFF3657B7)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'System architecture',
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _ArchitectureLayer(
            icon: Icons.phone_android_rounded,
            title: 'Flutter app',
            detail: 'Profile, jobs and resumes',
            color: Color(0xFF168FD0),
          ),
          const _ArchitectureConnector(),
          const _ArchitectureLayer(
            icon: Icons.cloud_outlined,
            title: 'Spring Boot API',
            detail: 'Portal services and data',
            color: Color(0xFF078B59),
          ),
          const _ArchitectureConnector(),
          const _ArchitectureLayer(
            icon: Icons.auto_awesome_rounded,
            title: 'Optional AI analysis',
            detail: 'Job-specific resume insights',
            color: Color(0xFF7651D5),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.description_outlined,
                  color: AppColors.secondaryText,
                  size: 18,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'PDF, DOC and DOCX resume support',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchitectureLayer extends StatelessWidget {
  const _ArchitectureLayer({
    required this.icon,
    required this.title,
    required this.detail,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFDCE5FA)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  detail,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchitectureConnector extends StatelessWidget {
  const _ArchitectureConnector();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 20,
      child: Center(
        child: Icon(Icons.south_rounded, color: Color(0xFF7182B5), size: 16),
      ),
    );
  }
}

class _DecisionFlow extends StatelessWidget {
  const _DecisionFlow({required this.onOpenRoute});

  final ValueChanged<String> onOpenRoute;

  static const _steps = [
    ('Create profile', Icons.person_outline_rounded, AppRoutes.profile),
    ('Browse matched jobs', Icons.work_outline_rounded, AppRoutes.jobs),
    ('Choose: analyze or apply', Icons.alt_route_rounded, AppRoutes.analysis),
    (
      'Track your applications',
      Icons.check_circle_outline_rounded,
      AppRoutes.appliedJobs,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.account_tree_rounded, color: Color(0xFF7651D5)),
              const SizedBox(width: 9),
              Text(
                'Detailed flow',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Choose AI analysis or apply directly',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var index = 0; index < _steps.length; index++) ...[
                OutlinedButton.icon(
                  onPressed: () => onOpenRoute(_steps[index].$3),
                  icon: Icon(_steps[index].$2, size: 17),
                  label: Text(_steps[index].$1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryText,
                    backgroundColor: const Color(0xFFF8F7FF),
                    side: const BorderSide(color: Color(0xFFE6DDFC)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                  ),
                ),
                if (index < _steps.length - 1)
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.mutedText,
                    size: 17,
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights();

  static const _items = [
    (Icons.person_search_rounded, 'Profile-based job matches'),
    (Icons.auto_awesome_rounded, 'Resume analysis is optional'),
    (Icons.tune_rounded, 'Job-specific resume insights'),
    (Icons.send_rounded, 'Apply with or without AI'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5EDE0)),
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 10,
        children: [
          for (final item in _items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Icon(item.$1, size: 16, color: AppColors.secondaryText),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    item.$2,
                    softWrap: true,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AppColors.primaryText),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ScoreMiniBar extends StatelessWidget {
  const _ScoreMiniBar({required this.label, required this.score});

  final String label;
  final double score;

  @override
  Widget build(BuildContext context) {
    final clamped = (score / 100).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            Text(
              '${score.round()}%',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.primaryText),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: clamped,
            minHeight: 7,
            backgroundColor: AppColors.lightGreen,
            color: AppColors.primaryGreen,
          ),
        ),
      ],
    );
  }
}
