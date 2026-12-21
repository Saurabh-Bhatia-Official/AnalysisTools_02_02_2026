import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/dashboard_stats.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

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
