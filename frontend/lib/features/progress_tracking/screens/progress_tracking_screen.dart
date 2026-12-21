import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/section_header.dart';
import '../providers/progress_provider.dart';
import '../widgets/monthly_progress_chart.dart';

/// Module 8: Progress tracking dashboard with dynamic charts and history feeds.
class ProgressTrackingScreen extends ConsumerWidget {
  const ProgressTrackingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final padding = Responsive.pagePadding(context);
    final progressAsync = ref.watch(progressProvider);

    return RefreshIndicator(
      color: AppColors.primaryGreen,
      onRefresh: () => ref.read(progressProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Track Your Progress',
              subtitle:
                  'Monitor resume analysis history, job matching scores, application statuses, and monthly trends.',
              trailing: OutlinedButton.icon(
                onPressed: () => ref.read(progressProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Refresh'),
              ),
            ),
            const SizedBox(height: 20),

            progressAsync.when(
              loading: () => const LoadingStateView(
                message: 'Loading your career progress data...',
              ),
              error: (err, _) => ErrorStateView(
                message: err.toString(),
                onRetry: () => ref.read(progressProvider.notifier).refresh(),
                onOpenSettings: () => context.go(AppRoutes.settings),
              ),
              data: (snapshot) {
                if (snapshot.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.trending_up_rounded,
                    title: 'No Progress History Recorded Yet',
                    message:
                        'Upload a resume, run AI analyses, and apply to matching jobs to populate your monthly charts and career progress timeline.',
                    actionLabel: 'Upload Resume',
                    onAction: () => context.go(AppRoutes.uploadResume),
                    secondaryActionLabel: 'Browse Jobs',
                    onSecondaryAction: () => context.go(AppRoutes.jobs),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MonthlyProgressChart(metrics: snapshot.monthlyMetrics),
                    const SizedBox(height: 20),

                    if (snapshot.careerMilestones.isNotEmpty) ...[
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Career Progress Indicators',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 14),
                            for (final m in snapshot.careerMilestones) ...[
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    m.label,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleSmall,
                                  ),
                                  Text(
                                    '${(m.progress * 100).round()}%',
                                    style: const TextStyle(
                                      color: AppColors.darkGreen,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.detail,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: m.progress,
                                  minHeight: 8,
                                  backgroundColor: AppColors.lightGreen,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // History Sections
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCol = constraints.maxWidth >= 900;

                        final analysisHistoryCard = AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Resume Analysis History',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              if (snapshot.analysisHistory.isEmpty)
                                Text(
                                  'No resume analyses recorded yet.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                )
                              else
                                for (final a in snapshot.analysisHistory)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.analytics_outlined,
                                      color: AppColors.primaryGreen,
                                    ),
                                    title: Text(
                                      a.resumeFileName,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      Formatters.shortDate(a.analyzedAt),
                                    ),
                                    trailing: StatusBadge(
                                      label: '${a.atsScore.round()}% ATS',
                                    ),
                                  ),
                            ],
                          ),
                        );

                        final applicationHistoryCard = AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Job Application History',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              if (snapshot.applicationHistory.isEmpty)
                                Text(
                                  'No job applications recorded yet.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                )
                              else
                                for (final app in snapshot.applicationHistory)
                                  ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: const Icon(
                                      Icons.work_outline_rounded,
                                      color: AppColors.primaryGreen,
                                    ),
                                    title: Text(
                                      app.jobTitle,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      '${app.companyName} • ${Formatters.shortDate(app.appliedAt)}',
                                    ),
                                    trailing: StatusBadge.fromStatus(
                                      app.status,
                                    ),
                                  ),
                            ],
                          ),
                        );

                        if (!twoCol) {
                          return Column(
                            children: [
                              analysisHistoryCard,
                              const SizedBox(height: 16),
                              applicationHistoryCard,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: analysisHistoryCard),
                            const SizedBox(width: 20),
                            Expanded(child: applicationHistoryCard),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 20),

                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Job Matching History',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 12),
                          if (snapshot.jobMatchingHistory.isEmpty)
                            Text(
                              'No job matching snapshots recorded yet.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            )
                          else
                            for (final match in snapshot.jobMatchingHistory)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                  Icons.auto_awesome_outlined,
                                  color: AppColors.primaryGreen,
                                ),
                                title: Text(match.roleTitle),
                                subtitle: Text(
                                  '${match.companyName} • ${Formatters.shortDate(match.matchedAt)}',
                                ),
                                trailing: StatusBadge(
                                  label:
                                      '${match.matchPercentage.round()}% Match',
                                ),
                              ),
                        ],
                      ),
                    ),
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
