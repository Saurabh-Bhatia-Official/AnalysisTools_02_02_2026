import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../models/application_history_entry.dart';
import '../../../models/job_application.dart';
import '../../../models/job_listing.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

/// Filter parameters for matching jobs search.
class JobFilterState {
  const JobFilterState({
    this.query = '',
    this.location = '',
    this.selectedSkills = const [],
  });

  final String query;
  final String location;
  final List<String> selectedSkills;

  JobFilterState copyWith({
    String? query,
    String? location,
    List<String>? selectedSkills,
  }) {
    return JobFilterState(
      query: query ?? this.query,
      location: location ?? this.location,
      selectedSkills: selectedSkills ?? this.selectedSkills,
    );
  }
}

class JobFilterNotifier extends Notifier<JobFilterState> {
  @override
  JobFilterState build() => const JobFilterState();

  void setQuery(String query) => state = state.copyWith(query: query);
  void setLocation(String location) =>
      state = state.copyWith(location: location);

  void addSkill(String skill) {
    final trimmed = skill.trim();
    if (trimmed.isEmpty || state.selectedSkills.contains(trimmed)) return;
    state = state.copyWith(selectedSkills: [...state.selectedSkills, trimmed]);
  }

  void removeSkill(String skill) {
    state = state.copyWith(
      selectedSkills: state.selectedSkills.where((s) => s != skill).toList(),
    );
  }

  void clearAll() => state = const JobFilterState();
}

final jobFilterProvider = NotifierProvider<JobFilterNotifier, JobFilterState>(
  JobFilterNotifier.new,
);

/// Manages matching job listings, save toggles, and applications.
class MatchingJobsNotifier extends AsyncNotifier<List<JobListing>> {
  @override
  Future<List<JobListing>> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null ||
        !session.isAuthenticated ||
        session.user?.role != 'CANDIDATE') {
      return const [];
    }
    final filter = ref.watch(jobFilterProvider);
    return ref
        .read(jobRepositoryProvider)
        .searchJobs(
          query: filter.query,
          location: filter.location,
          skills: filter.selectedSkills,
        );
  }

  Future<void> search() async {
    final filter = ref.read(jobFilterProvider);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(jobRepositoryProvider)
          .searchJobs(
            query: filter.query,
            location: filter.location,
            skills: filter.selectedSkills,
          ),
    );
  }

  Future<String?> toggleSave(
    String jobId, {
    required bool currentlySaved,
  }) async {
    try {
      final repository = ref.read(jobRepositoryProvider);
      final updated = currentlySaved ? null : await repository.saveJob(jobId);
      if (currentlySaved) {
        await repository.unsaveJob(jobId);
      }

      final list = List<JobListing>.from(state.value ?? const []);
      final idx = list.indexWhere((j) => j.id == jobId);
      if (idx >= 0) {
        list[idx] =
            updated?.copyWith(isSaved: true) ??
            list[idx].copyWith(isSaved: false);
        state = AsyncValue.data(list);
      }
      ref.invalidate(savedJobsProvider);
      ref.invalidate(jobDetailsProvider(jobId));
      ref.invalidate(recommendedJobsProvider);
      ref.invalidate(trendingJobsProvider);
      ref.invalidate(dashboardStatsProvider);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> apply(String jobId, {String? resumeId, String? analysisId}) async {
    try {
      final application = await ref
          .read(jobRepositoryProvider)
          .applyToJob(jobId, resumeId: resumeId, analysisId: analysisId);
      final updated = application.job.copyWith(
        isApplied: true,
        applicationStatus: application.status,
      );
      final list = List<JobListing>.from(state.value ?? const []);
      final idx = list.indexWhere((j) => j.id == jobId);
      if (idx >= 0) {
        list[idx] = updated;
        state = AsyncValue.data(list);
      }
      ref.invalidate(appliedJobsProvider);
      ref.invalidate(recommendedJobsProvider);
      ref.invalidate(trendingJobsProvider);
      ref.invalidate(dashboardStatsProvider);
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> withdrawApplication(String applicationId) async {
    try {
      final application = await ref
          .read(jobRepositoryProvider)
          .withdrawApplication(applicationId);
      final list = List<JobListing>.from(state.value ?? const []);
      final index = list.indexWhere((job) => job.id == application.job.id);
      if (index >= 0) {
        list[index] = application.job.copyWith(
          isApplied: true,
          applicationStatus: application.status,
        );
        state = AsyncValue.data(list);
      }
      ref.invalidate(appliedJobsProvider);
      ref.invalidate(myApplicationsProvider);
      ref.invalidate(applicationHistoryProvider(applicationId));
      ref.invalidate(dashboardStatsProvider);
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (error) {
      return error.toString();
    }
  }
}

final matchingJobsProvider =
    AsyncNotifierProvider<MatchingJobsNotifier, List<JobListing>>(
      MatchingJobsNotifier.new,
    );

final jobDetailsProvider = FutureProvider.family<JobListing, String>(
  (ref, jobId) => ref.read(jobRepositoryProvider).fetchJobById(jobId),
);

final adminJobsProvider = FutureProvider<List<JobListing>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'ADMIN') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchMyJobs();
});

final savedJobsProvider = FutureProvider<List<JobListing>>((ref) async {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchSavedJobs();
});

final appliedJobsProvider = FutureProvider<List<JobListing>>((ref) async {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchAppliedJobs();
});

final myApplicationsProvider = FutureProvider<List<JobApplication>>((
  ref,
) async {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchMyApplications();
});

final applicationHistoryProvider =
    FutureProvider.family<List<ApplicationHistoryEntry>, String>((ref, id) {
      return ref.read(jobRepositoryProvider).fetchApplicationHistory(id);
    });

final recommendedJobsProvider = FutureProvider<List<JobListing>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchRecommendations();
});

final trendingJobsProvider = FutureProvider<List<JobListing>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchTrendingJobs();
});

final similarJobsProvider = FutureProvider.family<List<JobListing>, String>((
  ref,
  id,
) {
  final session = ref.watch(authProvider).value;
  if (session == null ||
      !session.isAuthenticated ||
      session.user?.role != 'CANDIDATE') {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchSimilarJobs(id);
});
