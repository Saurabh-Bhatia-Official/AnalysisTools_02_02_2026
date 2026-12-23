import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../models/admin_analytics_stats.dart';
import '../../../repositories/repositories_provider.dart';

final adminAnalyticsProvider = FutureProvider<AdminAnalyticsStats>(
  (ref) => ref.read(adminRepositoryProvider).fetchAnalytics(),
);

class AdminAnalyticsScreen extends ConsumerWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analytics = ref.watch(adminAnalyticsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminAnalyticsProvider.future),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin analytics',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Live totals returned by the administrator dashboard API.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh analytics',
                onPressed: () => ref.invalidate(adminAnalyticsProvider),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 20),
          analytics.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => AppCard(
              child: Column(
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 36),
                  const SizedBox(height: 8),
                  Text('Unable to load admin analytics: $error'),
                  TextButton(
                    onPressed: () => ref.invalidate(adminAnalyticsProvider),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
            data: (stats) => _AnalyticsContent(stats: stats),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsContent extends StatelessWidget {
  const _AnalyticsContent({required this.stats});

  final AdminAnalyticsStats stats;

  @override
  Widget build(BuildContext context) {
    final metrics = <({String label, int value, IconData icon})>[
      (
        label: 'Total users',
        value: stats.totalUsers,
        icon: Icons.people_alt_outlined,
      ),
      (
        label: 'Candidates',
        value: stats.totalCandidates,
        icon: Icons.person_search_outlined,
      ),
      (label: 'Total jobs', value: stats.totalJobs, icon: Icons.work_outline),
      (
        label: 'Published jobs',
        value: stats.publishedJobs,
        icon: Icons.campaign_outlined,
      ),
      (
        label: 'Applications',
        value: stats.totalApplications,
        icon: Icons.assignment_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 3
                : constraints.maxWidth >= 620
                ? 2
                : 1;
            const gap = 14.0;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: metric.label,
                      value: metric.value,
                      icon: metric.icon,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Application pipeline',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (stats.totalApplications == 0)
                const EmptyStateView(
                  icon: Icons.bar_chart_outlined,
                  title: 'No application analytics yet',
                  message: 'Status breakdowns will appear when the API returns application records.',
                )
              else
                SizedBox(
                  height: 245,
                  child: BarChart(
                    BarChartData(
                      maxY: _chartMax(stats),
                      gridData: const FlGridData(
                        show: true,
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            getTitlesWidget: (value, meta) {
                              final labels = _statuses(stats);
                              final index = value.toInt();
                              if (index < 0 || index >= labels.length) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  labels[index].label,
                                  style: Theme.of(context).textTheme.labelSmall,
                                  textAlign: TextAlign.center,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (
                          var index = 0;
                          index < _statuses(stats).length;
                          index++
                        )
                          BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: _statuses(stats)[index].value.toDouble(),
                                color: _statuses(stats)[index].color,
                                width: 26,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Recruiter and company totals',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                stats.totalRecruiters == null || stats.totalCompanies == null
                    ? 'The dashboard API does not provide both recruiter and company totals. No values are estimated.'
                    : 'Recruiters: ${stats.totalRecruiters}  •  Companies: ${stats.totalCompanies}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  double _chartMax(AdminAnalyticsStats stats) {
    final values = _statuses(stats).map((item) => item.value);
    final largest = values.fold<int>(
      0,
      (current, value) => value > current ? value : current,
    );
    return largest == 0 ? 1 : largest * 1.2;
  }

  List<({String label, int value, Color color})> _statuses(
    AdminAnalyticsStats stats,
  ) => [
    (label: 'Pending', value: stats.pendingApplications, color: AppColors.info),
    (
      label: 'Shortlisted',
      value: stats.shortlistedApplications,
      color: AppColors.primaryGreen,
    ),
    (
      label: 'Accepted',
      value: stats.acceptedApplications,
      color: AppColors.darkGreen,
    ),
    (
      label: 'Rejected',
      value: stats.rejectedApplications,
      color: AppColors.error,
    ),
  ];
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        CircleAvatar(
          backgroundColor: AppColors.lightGreen,
          foregroundColor: AppColors.primaryGreen,
          child: Icon(icon),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                '$value',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
