import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/job_alert.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

class JobAlertsNotifier extends AsyncNotifier<List<JobAlert>> {
  @override
  Future<List<JobAlert>> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null ||
        !session.isAuthenticated ||
        session.user?.role != 'CANDIDATE') {
      return const [];
    }
    return ref.read(jobAlertRepositoryProvider).fetchAll();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(jobAlertRepositoryProvider).fetchAll(),
    );
  }

  Future<void> create(JobAlert alert) async {
    await ref.read(jobAlertRepositoryProvider).create(alert);
    await refresh();
  }

  Future<void> updateAlert(JobAlert alert) async {
    await ref.read(jobAlertRepositoryProvider).update(alert);
    await refresh();
  }

  Future<void> setActive(String id, bool active) async {
    await ref.read(jobAlertRepositoryProvider).setActive(id, active);
    await refresh();
  }

  Future<void> delete(String id) async {
    await ref.read(jobAlertRepositoryProvider).delete(id);
    await refresh();
  }
}

final jobAlertsProvider =
    AsyncNotifierProvider<JobAlertsNotifier, List<JobAlert>>(
      JobAlertsNotifier.new,
    );
