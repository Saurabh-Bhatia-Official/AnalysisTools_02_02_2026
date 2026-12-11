import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/resume_analysis.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';

/// Holds the current resume analysis result and history from the backend API.
class AnalysisNotifier extends AsyncNotifier<ResumeAnalysis?> {
  @override
  Future<ResumeAnalysis?> build() async {
    final session = ref.watch(authProvider).value;
    if (session == null || !session.isAuthenticated) {
      return null;
    }
    final list = await ref.read(analysisRepositoryProvider).fetchAnalyses();
    return list.isNotEmpty ? list.first : null;
  }

  Future<void> analyzeResume(String resumeId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(analysisRepositoryProvider).analyzeResume(resumeId),
    );
  }

  Future<void> loadAnalysis(String analysisId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(analysisRepositoryProvider).fetchAnalysisById(analysisId),
    );
  }

  Future<void> refreshLatest() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      if (session == null || !session.isAuthenticated) {
        return null;
      }
      final list = await ref.read(analysisRepositoryProvider).fetchAnalyses();
      return list.isNotEmpty ? list.first : null;
    });
  }
}

final analysisProvider =
    AsyncNotifierProvider<AnalysisNotifier, ResumeAnalysis?>(
      AnalysisNotifier.new,
    );
