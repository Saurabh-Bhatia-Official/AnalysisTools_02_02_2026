import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/services/api_exception.dart';
import 'package:frontend/features/resume_analysis/providers/analysis_provider.dart';
import 'package:frontend/features/resume_analysis/screens/resume_analysis_screen.dart';
import 'package:frontend/features/resume_upload/providers/resume_provider.dart';
import 'package:frontend/models/ai_provider_key.dart';
import 'package:frontend/models/resume_analysis.dart';
import 'package:frontend/models/resume_document.dart';

class _StubResumesNotifier extends ResumesNotifier {
  _StubResumesNotifier(this.documents);

  final List<ResumeDocument> documents;

  @override
  Future<List<ResumeDocument>> build() async => documents;
}

class _CapturingAnalysisNotifier extends AnalysisNotifier {
  _CapturingAnalysisNotifier(this.onAnalyze);

  final void Function(String resumeId, ResumeAnalysisOptions options) onAnalyze;

  @override
  Future<ResumeAnalysis?> build() async => null;

  @override
  Future<void> analyzeResume(
    String resumeId, {
    required ResumeAnalysisOptions options,
  }) async {
    onAnalyze(resumeId, options);
  }
}

class _AnalysisErrorNotifier extends AnalysisNotifier {
  _AnalysisErrorNotifier(this.error, this.onAnalyze);

  final ApiException error;
  final VoidCallback onAnalyze;

  @override
  Future<ResumeAnalysis?> build() async => throw error;

  @override
  Future<void> analyzeResume(
    String resumeId, {
    required ResumeAnalysisOptions options,
  }) async {
    onAnalyze();
  }
}

void main() {
  testWidgets(
    'enables analysis after model entry and submits selected Gemini configuration',
    (tester) async {
      String? analyzedResumeId;
      ResumeAnalysisOptions? submittedOptions;
      final resume = ResumeDocument(
        id: '12',
        fileName: 'resume.pdf',
        fileSizeBytes: 1200,
        fileType: 'pdf',
        uploadedAt: DateTime.utc(2026, 12, 16),
      );
      const apiKey = AIProviderKey(
        id: '4',
        provider: AIProvider.gemini,
        keyName: 'Gemini key',
        maskedKey: '************9876',
        active: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            resumesProvider.overrideWith(() => _StubResumesNotifier([resume])),
            aiProviderKeysProvider.overrideWith((ref) async => [apiKey]),
            analysisHistoryProvider.overrideWith((ref) async => const []),
            analysisProvider.overrideWith(
              () => _CapturingAnalysisNotifier((resumeId, options) {
                analyzedResumeId = resumeId;
                submittedOptions = options;
              }),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(body: ResumeAnalysisScreen(initialResumeId: '12')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final runButton = find.widgetWithText(FilledButton, 'Run AI Analysis');
      expect(tester.widget<FilledButton>(runButton).onPressed, isNull);

      await tester.enterText(find.byType(TextFormField), 'gemini-2.5-flash');
      await tester.pump();

      expect(tester.widget<FilledButton>(runButton).onPressed, isNotNull);
      await tester.tap(runButton);
      await tester.pump();

      expect(analyzedResumeId, '12');
      expect(submittedOptions?.provider, AIProvider.gemini);
      expect(submittedOptions?.apiKeyId, '4');
      expect(submittedOptions?.model, 'gemini-2.5-flash');
      expect(submittedOptions?.analysisType, 'COMPLETE');
    },
  );

  testWidgets('offers manual retry only for temporary provider failures', (
    tester,
  ) async {
    var retryCount = 0;
    final resume = ResumeDocument(
      id: '12',
      fileName: 'resume.pdf',
      fileSizeBytes: 1200,
      fileType: 'pdf',
      uploadedAt: DateTime.utc(2026, 12, 16),
    );
    const apiKey = AIProviderKey(
      id: '4',
      provider: AIProvider.gemini,
      keyName: 'Gemini key',
      maskedKey: '************9876',
      active: true,
    );
    _AnalysisErrorNotifier? notifier;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumesProvider.overrideWith(() => _StubResumesNotifier([resume])),
          aiProviderKeysProvider.overrideWith((ref) async => [apiKey]),
          analysisHistoryProvider.overrideWith((ref) async => const []),
          analysisProvider.overrideWith(() {
            notifier = _AnalysisErrorNotifier(
              const ApiException(
                message: 'Gemini is temporarily unavailable.',
                isRetryable: true,
              ),
              () => retryCount++,
            );
            return notifier!;
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ResumeAnalysisScreen(initialResumeId: '12')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'gemini-2.5-flash');
    await tester.pump();

    final retryButton = find.widgetWithText(FilledButton, 'Retry');
    expect(retryButton, findsOneWidget);
    await tester.ensureVisible(retryButton);
    await tester.pumpAndSettle();
    await tester.tap(retryButton);
    await tester.pump();
    expect(retryCount, 1);
  });

  testWidgets('does not offer retry for authentication or validation errors', (
    tester,
  ) async {
    final resume = ResumeDocument(
      id: '12',
      fileName: 'resume.pdf',
      fileSizeBytes: 1200,
      fileType: 'pdf',
      uploadedAt: DateTime.utc(2026, 12, 16),
    );
    const apiKey = AIProviderKey(
      id: '4',
      provider: AIProvider.gemini,
      keyName: 'Gemini key',
      maskedKey: '************9876',
      active: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumesProvider.overrideWith(() => _StubResumesNotifier([resume])),
          aiProviderKeysProvider.overrideWith((ref) async => [apiKey]),
          analysisHistoryProvider.overrideWith((ref) async => const []),
          analysisProvider.overrideWith(
            () => _AnalysisErrorNotifier(
              const ApiException(
                message: 'Authentication required. Please sign in.',
                isUnauthorized: true,
              ),
              () {},
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ResumeAnalysisScreen(initialResumeId: '12')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'gemini-2.5-flash');
    await tester.pump();

    expect(find.widgetWithText(FilledButton, 'Retry'), findsNothing);
  });
}
