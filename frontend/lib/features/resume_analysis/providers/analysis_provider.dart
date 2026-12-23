import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_exception.dart';
import '../../../models/ai_provider_key.dart';
import '../../../models/auth_session.dart';
import '../../../models/resume_analysis.dart';
import '../../../repositories/repositories_provider.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../dashboard/providers/dashboard_provider.dart';

/// Holds the current resume analysis result and history from the backend API.
class AnalysisNotifier extends AsyncNotifier<ResumeAnalysis?> {
  @override
  Future<ResumeAnalysis?> build() async {
    final session = ref.watch(authProvider).value;
    final accessToken = _accessTokenFor(session);
    if (accessToken == null) {
      return null;
    }
    final list = await ref
        .read(analysisRepositoryProvider)
        .fetchAnalyses(accessToken: accessToken);
    return list.isNotEmpty ? list.first : null;
  }

  Future<void> analyzeResume(
    String resumeId, {
    required ResumeAnalysisOptions options,
  }) async {
    final accessToken = _accessTokenFor(ref.read(authProvider).value);
    if (accessToken == null) {
      state = AsyncValue.error(
        const ApiException(
          message: 'Authentication required. Please sign in.',
          isUnauthorized: true,
        ),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(analysisRepositoryProvider)
          .analyzeResume(resumeId, options: options, accessToken: accessToken),
    );
    ref.invalidate(analysisHistoryProvider);
    ref.invalidate(dashboardStatsProvider);
  }

  Future<void> loadAnalysis(String analysisId) async {
    final accessToken = _accessTokenFor(ref.read(authProvider).value);
    if (accessToken == null) {
      state = AsyncValue.error(
        const ApiException(
          message: 'Authentication required. Please sign in.',
          isUnauthorized: true,
        ),
        StackTrace.current,
      );
      return;
    }

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref
          .read(analysisRepositoryProvider)
          .fetchAnalysisById(analysisId, accessToken: accessToken),
    );
  }

  Future<void> refreshLatest() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final session = ref.read(authProvider).value;
      final accessToken = _accessTokenFor(session);
      if (accessToken == null) {
        return null;
      }
      final list = await ref
          .read(analysisRepositoryProvider)
          .fetchAnalyses(accessToken: accessToken);
      return list.isNotEmpty ? list.first : null;
    });
  }
}

final analysisProvider =
    AsyncNotifierProvider<AnalysisNotifier, ResumeAnalysis?>(
      AnalysisNotifier.new,
    );

final analysisHistoryProvider = FutureProvider<List<ResumeAnalysis>>((ref) {
  final session = ref.watch(authProvider).value;
  final accessToken = _accessTokenFor(session);
  if (accessToken == null) {
    return const [];
  }
  return ref
      .read(analysisRepositoryProvider)
      .fetchAnalyses(accessToken: accessToken);
});

final aiProviderKeysProvider = FutureProvider<List<AIProviderKey>>((ref) {
  final session = ref.watch(authProvider).value;
  if (session == null || !session.isAuthenticated) {
    return const [];
  }
  return ref.read(aiProviderKeyRepositoryProvider).fetchKeys();
});

String? _accessTokenFor(AuthSession? session) {
  if (session == null || !session.isAuthenticated) return null;
  final token = session.token?.trim();
  return token == null || token.isEmpty ? null : token;
}
