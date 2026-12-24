import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/sample_jobs.dart';
import '../../../core/services/api_exception.dart';
import '../../../core/services/storage_service.dart';
import '../../../models/job_listing.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Filter and sort parameters for matching jobs search.
class JobFilterState {
  const JobFilterState({
    this.query = '',
    this.location = '',
    this.selectedSkills = const [],
    this.experienceLevel,
    this.workMode,
    this.minSalaryLpa,
    this.sortBy = 'relevance',
  });

  final String query;
  final String location;
  final List<String> selectedSkills;
  final String? experienceLevel;
  final String? workMode;
  final double? minSalaryLpa;
  final String sortBy; // relevance, newest, title

  bool get hasAnyFilter =>
      query.isNotEmpty ||
      location.isNotEmpty ||
      selectedSkills.isNotEmpty ||
      (experienceLevel?.isNotEmpty ?? false) ||
      (workMode?.isNotEmpty ?? false) ||
      minSalaryLpa != null ||
      sortBy != 'relevance';

  Map<String, dynamic> toJson() => {
    'query': query,
    'location': location,
    'selectedSkills': selectedSkills,
    'experienceLevel': experienceLevel,
    'workMode': workMode,
    'minSalaryLpa': minSalaryLpa,
    'sortBy': sortBy,
  };

  factory JobFilterState.fromJson(Map<String, dynamic> json) {
    return JobFilterState(
      query: json['query']?.toString() ?? '',
      location: json['location']?.toString() ?? '',
      selectedSkills: (json['selectedSkills'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      experienceLevel: json['experienceLevel']?.toString(),
      workMode: json['workMode']?.toString(),
      minSalaryLpa: (json['minSalaryLpa'] as num?)?.toDouble(),
      sortBy: json['sortBy']?.toString() ?? 'relevance',
    );
  }

  JobFilterState copyWith({
    String? query,
    String? location,
    List<String>? selectedSkills,
    String? experienceLevel,
    bool clearExperienceLevel = false,
    String? workMode,
    bool clearWorkMode = false,
    double? minSalaryLpa,
    bool clearMinSalary = false,
    String? sortBy,
  }) {
    return JobFilterState(
      query: query ?? this.query,
      location: location ?? this.location,
      selectedSkills: selectedSkills ?? this.selectedSkills,
      experienceLevel: clearExperienceLevel
          ? null
          : (experienceLevel ?? this.experienceLevel),
      workMode: clearWorkMode ? null : (workMode ?? this.workMode),
      minSalaryLpa: clearMinSalary ? null : (minSalaryLpa ?? this.minSalaryLpa),
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

class JobFilterNotifier extends Notifier<JobFilterState> {
  @override
  JobFilterState build() {
    final saved = ref
        .read(storageServiceProvider)
        .getJsonMap(StorageService.localJobFiltersKey);
    if (saved != null) {
      return JobFilterState.fromJson(saved);
    }
    return const JobFilterState();
  }

  void setQuery(String query) => state = state.copyWith(query: query);
  void setLocation(String location) =>
      state = state.copyWith(location: location);
  void setExperienceLevel(String? level) => state = state.copyWith(
    experienceLevel: level,
    clearExperienceLevel: level == null || level.isEmpty,
  );
  void setWorkMode(String? mode) => state = state.copyWith(
    workMode: mode,
    clearWorkMode: mode == null || mode.isEmpty,
  );
  void setMinSalaryLpa(double? minSalary) => state = state.copyWith(
    minSalaryLpa: minSalary,
    clearMinSalary: minSalary == null,
  );
  void setSortBy(String sortBy) => state = state.copyWith(sortBy: sortBy);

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

  Future<void> saveFiltersLocally() async {
    await ref
        .read(storageServiceProvider)
        .setJsonMap(StorageService.localJobFiltersKey, state.toJson());
  }

  Future<void> clearAll() async {
    state = const JobFilterState();
    await ref
        .read(storageServiceProvider)
        .removeKey(StorageService.localJobFiltersKey);
  }
}

final jobFilterProvider = NotifierProvider<JobFilterNotifier, JobFilterState>(
  JobFilterNotifier.new,
);

List<JobListing> _applyClientFiltersAndSort(
  List<JobListing> source,
  JobFilterState filter, {
  Set<String> localSavedIds = const {},
}) {
  final q = filter.query.trim().toLowerCase();
  final loc = filter.location.trim().toLowerCase();
  final exp = filter.experienceLevel?.trim().toLowerCase();
  final mode = filter.workMode?.trim().toLowerCase();
  final minSal = filter.minSalaryLpa;

  var filtered = source.map((job) {
    final isSavedLocally = localSavedIds.contains(job.id);
    return isSavedLocally && !job.isSaved ? job.copyWith(isSaved: true) : job;
  }).where((job) {
    if (q.isNotEmpty) {
      final hay =
          '${job.title} ${job.companyName} ${job.requiredSkills.join(' ')}'
              .toLowerCase();
      if (!hay.contains(q)) return false;
    }
    if (loc.isNotEmpty && !job.location.toLowerCase().contains(loc)) {
      return false;
    }
    if (filter.selectedSkills.isNotEmpty) {
      final jobSkills = job.requiredSkills.map((s) => s.toLowerCase()).toSet();
      for (final req in filter.selectedSkills) {
        if (!jobSkills.any((js) => js.contains(req.toLowerCase()))) {
          return false;
        }
      }
    }
    if (exp != null && exp.isNotEmpty) {
      final jobExp = (job.experienceLevel ?? '').toLowerCase();
      if (!jobExp.contains(exp)) return false;
    }
    if (mode != null && mode.isNotEmpty) {
      if (!job.workMode.toLowerCase().contains(mode)) return false;
    }
    if (minSal != null) {
      final maxVal = job.salaryMax ?? job.salaryMin;
      if (maxVal != null && maxVal < minSal) return false;
    }
    return true;
  }).toList();

  switch (filter.sortBy) {
    case 'newest':
      filtered.sort(
        (a, b) => (b.postedAt ?? DateTime(1970))
            .compareTo(a.postedAt ?? DateTime(1970)),
      );
    case 'title':
      filtered.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
    default:
      filtered.sort(
        (a, b) => b.matchPercentage.compareTo(a.matchPercentage),
      );
  }
  return filtered;
}

/// Manages matching job listings, save toggles (online + local offline), and applications.
class MatchingJobsNotifier extends AsyncNotifier<List<JobListing>> {
  Set<String> _localSavedIds(StorageService storage) {
    return storage
        .getJsonList(StorageService.localSavedJobsKey)
        .map((m) => m['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<void> _toggleLocalSavedJob(
    StorageService storage,
    JobListing job,
    bool save,
  ) async {
    final list = List<Map<String, dynamic>>.from(
      storage.getJsonList(StorageService.localSavedJobsKey),
    );
    list.removeWhere((m) => m['id']?.toString() == job.id);
    if (save) {
      list.insert(0, job.copyWith(isSaved: true).toJson());
    }
    await storage.setJsonList(StorageService.localSavedJobsKey, list);
  }

  @override
  Future<List<JobListing>> build() async {
    final session = ref.watch(authProvider).value;
    final filter = ref.watch(jobFilterProvider);
    final storage = ref.read(storageServiceProvider);
    final localSaved = _localSavedIds(storage);

    if (session == null ||
        !session.isAuthenticated ||
        session.user?.role != 'CANDIDATE') {
      return const [];
    }
    final remote = await ref
        .read(jobRepositoryProvider)
        .searchJobs(
          query: filter.query,
          location: filter.location,
          skills: filter.selectedSkills,
        );
    return _applyClientFiltersAndSort(
      remote,
      filter,
      localSavedIds: localSaved,
    );
  }

  Future<void> search() async {
    final session = ref.read(authProvider).value;
    final filter = ref.read(jobFilterProvider);
    final storage = ref.read(storageServiceProvider);
    final localSaved = _localSavedIds(storage);

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      if (session == null || !session.isAuthenticated) {
        return _applyClientFiltersAndSort(
          SampleJobs.listings,
          filter,
          localSavedIds: localSaved,
        );
      }
      final remote = await ref
          .read(jobRepositoryProvider)
          .searchJobs(
            query: filter.query,
            location: filter.location,
            skills: filter.selectedSkills,
          );
      return _applyClientFiltersAndSort(
        remote,
        filter,
        localSavedIds: localSaved,
      );
    });
  }

  Future<String?> toggleSave(
    String jobId, {
    required bool currentlySaved,
  }) async {
    final session = ref.read(authProvider).value;
    final storage = ref.read(storageServiceProvider);
    final list = List<JobListing>.from(state.value ?? const []);
    final idx = list.indexWhere((j) => j.id == jobId);
    final targetJob = idx >= 0
        ? list[idx]
        : SampleJobs.listings.cast<JobListing?>().firstWhere(
            (j) => j?.id == jobId,
            orElse: () => null,
          );

    if (session == null || !session.isAuthenticated) {
      if (targetJob != null) {
        await _toggleLocalSavedJob(storage, targetJob, !currentlySaved);
      }
      if (idx >= 0) {
        list[idx] = list[idx].copyWith(isSaved: !currentlySaved);
        state = AsyncValue.data(list);
      }
      ref.invalidate(savedJobsProvider);
      ref.invalidate(jobDetailsProvider(jobId));
      return null;
    }

    try {
      final repository = ref.read(jobRepositoryProvider);
      final updated = currentlySaved ? null : await repository.saveJob(jobId);
      if (currentlySaved) {
        await repository.unsaveJob(jobId);
      }
      if (updated != null || targetJob != null) {
        await _toggleLocalSavedJob(
          storage,
          updated ?? targetJob!,
          !currentlySaved,
        );
      }

      if (idx >= 0) {
        list[idx] =
            updated?.copyWith(isSaved: true) ??
            list[idx].copyWith(isSaved: false);
        state = AsyncValue.data(list);
      }
      ref.invalidate(savedJobsProvider);
      ref.invalidate(jobDetailsProvider(jobId));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> apply(String jobId, {String? resumeId}) async {
    final session = ref.read(authProvider).value;
    final storage = ref.read(storageServiceProvider);
    if (session == null || !session.isAuthenticated) {
      final drafts = Map<String, dynamic>.from(
        storage.getJsonMap(StorageService.localApplyDraftsKey) ?? {},
      );
      drafts[jobId] = {
        'jobId': jobId,
        'resumeId': resumeId,
        'savedAt': DateTime.now().toIso8601String(),
      };
      await storage.setJsonMap(StorageService.localApplyDraftsKey, drafts);
      return 'Offline draft saved locally. Sign in to submit live applications.';
    }
    try {
      final application = await ref
          .read(jobRepositoryProvider)
          .applyToJob(jobId, resumeId: resumeId);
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
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }
}

final matchingJobsProvider =
    AsyncNotifierProvider<MatchingJobsNotifier, List<JobListing>>(
      MatchingJobsNotifier.new,
    );

final jobDetailsProvider = FutureProvider.family<JobListing, String>((
  ref,
  jobId,
) async {
  final session = ref.watch(authProvider).value;
  final storage = ref.read(storageServiceProvider);
  final localSaved = storage
      .getJsonList(StorageService.localSavedJobsKey)
      .map(JobListing.fromJson)
      .toList();

  if (session == null || !session.isAuthenticated) {
    final fromSaved = localSaved.cast<JobListing?>().firstWhere(
      (j) => j?.id == jobId,
      orElse: () => null,
    );
    if (fromSaved != null) return fromSaved;
    final fromSample = SampleJobs.listings.cast<JobListing?>().firstWhere(
      (j) => j?.id == jobId,
      orElse: () => null,
    );
    if (fromSample != null) {
      final isSaved = localSaved.any((j) => j.id == jobId);
      return fromSample.copyWith(isSaved: isSaved);
    }
  }
  return ref.read(jobRepositoryProvider).fetchJobById(jobId);
});

final adminJobsProvider = FutureProvider<List<JobListing>>(
  (ref) => ref.read(jobRepositoryProvider).fetchMyJobs(),
);

final savedJobsProvider = FutureProvider<List<JobListing>>((ref) async {
  final session = ref.watch(authProvider).value;
  final storage = ref.read(storageServiceProvider);
  final localSaved = storage
      .getJsonList(StorageService.localSavedJobsKey)
      .map(JobListing.fromJson)
      .toList();

  if (session == null || !session.isAuthenticated) {
    return localSaved;
  }
  if (session.user?.role != 'CANDIDATE') {
    return const [];
  }
  try {
    final remote = await ref.read(jobRepositoryProvider).fetchSavedJobs();
    final merged = <String, JobListing>{
      for (final j in localSaved) j.id: j,
      for (final j in remote) j.id: j.copyWith(isSaved: true),
    };
    return merged.values.toList();
  } catch (_) {
    return localSaved;
  }
});

final appliedJobsProvider = FutureProvider<List<JobListing>>((ref) async {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) {
    return const [];
  }
  return ref.read(jobRepositoryProvider).fetchAppliedJobs();
});
