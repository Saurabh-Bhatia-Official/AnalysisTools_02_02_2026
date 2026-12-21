import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/progress_snapshot.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Fetches career progress charts and historical activity from the API.
class ProgressNotifier extends AsyncNotifier<ProgressSnapshot> {
  @override
  Future<ProgressSnapshot> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return const ProgressSnapshot();
    }
    return ref.read(progressRepositoryProvider).fetchProgressOverview();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return const ProgressSnapshot();
      }
      return ref.read(progressRepositoryProvider).fetchProgressOverview();
    });
  }
}

final progressProvider =
    AsyncNotifierProvider<ProgressNotifier, ProgressSnapshot>(
      ProgressNotifier.new,
    );
