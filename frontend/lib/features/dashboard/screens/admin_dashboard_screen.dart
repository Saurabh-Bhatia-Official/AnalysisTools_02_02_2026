import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/metric_stat_card.dart';
import '../../../models/dashboard_stats.dart';
import '../providers/dashboard_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _pickCustomRange(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final current = ref.read(adminAnalyticsRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: current.from != null && current.to != null
          ? DateTimeRange(start: current.from!, end: current.to!)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 30)),
              end: now,
            ),
    );
    if (picked == null) return;
    final label =
        '${Formatters.shortDate(picked.start)} – ${Formatters.shortDate(picked.end)}';
    ref
        .read(adminAnalyticsRangeProvider.notifier)
        .select(
          AdminAnalyticsRange(
            from: picked.start,
            to: picked.end,
            label: label,
          ),
        );
  }

  void _selectPreset(WidgetRef ref, int? days, String label) {
    if (days == null) {
      ref.read(adminAnalyticsRangeProvider.notifier).clear();
      return;
    }
    final now = DateTime.now();
    ref
        .read(adminAnalyticsRangeProvider.notifier)
        .select(
          AdminAnalyticsRange(
            from: now.subtract(Duration(days: days)),
            to: now,
            label: label,
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(adminAnalyticsRangeProvider);
    final stats = ref.watch(adminDashboardProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(adminDashboardProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: Responsive.pagePadding(context),
        children: [
          Text(
            'Admin analytics',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Platform users, jobs, moderation status, applications, and AI adoption.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final preset in const <(int?, String)>[
                (null, 'All time'),
                (7, 'Last 7 days'),
                (30, 'Last 30 days'),
                (90, 'Last 90 days'),
              ])
                ChoiceChip(
                  label: Text(preset.$2),
                  selected: range.label == preset.$2,
                  onSelected: (_) => _selectPreset(ref, preset.$1, preset.$2),
                ),
              ActionChip(
                avatar: const Icon(Icons.date_range_outlined, size: 16),
                label: Text(
                  const {
                        'All time',
                        'Last 7 days',
                        'Last 30 days',
                        'Last 90 days',
                      }.contains(range.label)
                      ? 'Custom range'
                      : range.label,
                ),
                onPressed: () => _pickCustomRange(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 20),
          stats.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => ErrorStateView(
              title: 'Unable to load admin analytics',
              message: error.toString(),
              onRetry: () => ref.invalidate(adminDashboardProvider),
            ),
            data: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricsGrid(data: data),
                const SizedBox(height: 20),
                if (data.totalUsers == 0 &&
                    data.totalJobs == 0 &&
                    data.totalApplications == 0 &&
                    data.totalAnalyses == 0)
                  EmptyStateView(
                    icon: Icons.bar_chart_outlined,
                    title: 'No activity in this date range',
                    message:
                        'Try expanding the date filter to view platform analytics.',
                    actionLabel: 'Show all time',
                    onAction: () => _selectPreset(ref, null, 'All time'),
                  )
                else ...[
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 900;
                      final appChart = _DistributionBarCard(
                        title: 'Application status distribution',
                        subtitle: '${data.totalApplications} total applications',
                        bars: [
                          _BarDatum('Pending', data.pendingApplications, AppColors.warning),
                          _BarDatum('Shortlisted', data.shortlistedApplications, AppColors.info),
                          _BarDatum('Accepted', data.acceptedApplications, AppColors.success),
                          _BarDatum('Rejected', data.rejectedApplications, AppColors.error),
                          _BarDatum('Withdrawn', data.withdrawnApplications, AppColors.secondaryText),
                        ],
                      );
                      final moderationChart = _DistributionBarCard(
                        title: 'Job moderation status',
                        subtitle: '${data.totalJobs} total jobs (${data.publishedJobs} published)',
                        bars: [
                          _BarDatum('Approved', data.approvedJobs, AppColors.success),
                          _BarDatum('Rejected', data.rejectedJobs, AppColors.error),
                          _BarDatum('Deactivated', data.deactivatedJobs, AppColors.warning),
                          _BarDatum('Suspended', data.suspendedJobs, AppColors.secondaryText),
                        ],
                      );
                      if (!wide) {
                        return Column(
                          children: [
                            appChart,
                            const SizedBox(height: 16),
                            moderationChart,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: appChart),
                          const SizedBox(width: 16),
                          Expanded(child: moderationChart),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  _AiAdoptionCard(data: data),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.adminUsers),
                      icon: const Icon(Icons.manage_accounts_outlined),
                      label: const Text('Manage users'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.jobModeration),
                      icon: const Icon(Icons.gavel_outlined),
                      label: const Text('Moderate jobs'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutes.adminJobs),
                      icon: const Icon(Icons.edit_note_outlined),
                      label: const Text('Manage jobs'),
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

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({required this.data});
  final DashboardStats data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 600
            ? 2
            : 1;
        const gap = 14.0;
        final width = (constraints.maxWidth - (columns - 1) * gap) / columns;
        final metrics = <Widget>[
          MetricStatCard(
            label: 'Total users',
            value: '${data.totalUsers}',
            icon: Icons.people_outline_rounded,
            subtitle: '${data.totalCandidates} candidates • ${data.totalAdmins} admins',
            onTap: () => context.go(AppRoutes.adminUsers),
          ),
          MetricStatCard(
            label: 'Recruiters',
            value: '${data.totalRecruiters}',
            icon: Icons.badge_outlined,
            accentColor: AppColors.info,
            accentSurface: AppColors.infoSurface,
            subtitle: 'Accounts posting jobs',
            onTap: () => context.go(AppRoutes.adminUsers),
          ),
          MetricStatCard(
            label: 'Companies',
            value: '${data.totalCompanies}',
            icon: Icons.business_outlined,
            accentColor: AppColors.primaryGreen,
            subtitle: 'Distinct hiring orgs',
            onTap: () => context.go(AppRoutes.adminJobs),
          ),
          MetricStatCard(
            label: 'Active users',
            value: '${data.activeUsers}',
            icon: Icons.verified_user_outlined,
            accentColor: AppColors.success,
          ),
          MetricStatCard(
            label: 'Suspended users',
            value: '${data.suspendedUsers}',
            icon: Icons.block_outlined,
            accentColor: AppColors.error,
            accentSurface: AppColors.errorSurface,
            onTap: () => context.go(AppRoutes.adminUsers),
          ),
          MetricStatCard(
            label: 'Active jobs',
            value: '${data.activeJobs}',
            icon: Icons.work_outline_rounded,
            subtitle: '${data.draftJobs} draft • ${data.closedJobs} closed',
            onTap: () => context.go(AppRoutes.adminJobs),
          ),
          MetricStatCard(
            label: 'Applications',
            value: '${data.totalApplications}',
            icon: Icons.fact_check_outlined,
          ),
          MetricStatCard(
            label: 'Resume analyses',
            value: '${data.totalAnalyses}',
            icon: Icons.analytics_outlined,
          ),
          MetricStatCard(
            label: 'AI assisted',
            value: '${data.aiAssistedApplications}',
            icon: Icons.auto_awesome_outlined,
            accentColor: const Color(0xFF7651D5),
          ),
          MetricStatCard(
            label: 'Direct applications',
            value: '${data.directApplications}',
            icon: Icons.send_outlined,
          ),
        ];
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in metrics) SizedBox(width: width, child: item),
          ],
        );
      },
    );
  }
}

class _BarDatum {
  const _BarDatum(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

class _DistributionBarCard extends StatelessWidget {
  const _DistributionBarCard({
    required this.title,
    required this.subtitle,
    required this.bars,
  });

  final String title;
  final String subtitle;
  final List<_BarDatum> bars;

  @override
  Widget build(BuildContext context) {
    final maxValue = bars.fold<int>(
      1,
      (max, item) => item.value > max ? item.value : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: (maxValue * 1.2).ceilToDouble(),
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= bars.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            bars[idx].label,
                            style: const TextStyle(fontSize: 10.5),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < bars.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: bars[i].value.toDouble(),
                          color: bars[i].color,
                          width: 24,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiAdoptionCard extends StatelessWidget {
  const _AiAdoptionCard({required this.data});
  final DashboardStats data;

  @override
  Widget build(BuildContext context) {
    final total = data.aiAssistedApplications + data.directApplications;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI-assisted vs direct applications',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: (data.aiAnalysisAdoptionRate / 100).clamp(0.0, 1.0),
            minHeight: 10,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              Text(
                '${data.aiAnalysisAdoptionRate.toStringAsFixed(1)}% AI-assisted adoption',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text('AI-assisted: ${data.aiAssistedApplications}'),
              Text('Direct: ${data.directApplications}'),
              if (total > 0) Text('Total tracked: $total'),
            ],
          ),
        ],
      ),
    );
  }
}
