import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/dashboard_stats.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Optional date range applied to administrator analytics.
class AdminAnalyticsRange {
  const AdminAnalyticsRange({this.from, this.to, this.label = 'All time'});
  final DateTime? from;
  final DateTime? to;
  final String label;
}

class AdminAnalyticsRangeNotifier extends Notifier<AdminAnalyticsRange> {
  @override
  AdminAnalyticsRange build() => const AdminAnalyticsRange();

  void select(AdminAnalyticsRange range) => state = range;
  void clear() => state = const AdminAnalyticsRange();
}

final adminAnalyticsRangeProvider =
    NotifierProvider<AdminAnalyticsRangeNotifier, AdminAnalyticsRange>(
      AdminAnalyticsRangeNotifier.new,
    );

/// Loads dashboard summary statistics for the signed-in user.
class DashboardStatsNotifier extends AsyncNotifier<DashboardStats> {
  @override
  Future<DashboardStats> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const DashboardStats();
    }
    return ref.read(profileRepositoryProvider).fetchDashboardStats();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return const DashboardStats();
      }
      return ref.read(profileRepositoryProvider).fetchDashboardStats();
    });
  }
}

final dashboardStatsProvider =
    AsyncNotifierProvider<DashboardStatsNotifier, DashboardStats>(
      DashboardStatsNotifier.new,
    );

final adminDashboardProvider = FutureProvider<DashboardStats>((ref) {
  final session = ref.watch(authProvider).value;
  if (session?.user?.role != 'ADMIN') return const DashboardStats();
  final range = ref.watch(adminAnalyticsRangeProvider);
  return ref
      .read(profileRepositoryProvider)
      .fetchAdminDashboardStats(from: range.from, to: range.to);
});
