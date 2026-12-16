import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/app.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/core/utils/file_validator.dart';
import 'package:frontend/core/widgets/app_shell.dart';
import 'package:frontend/features/analysis_results/screens/analysis_results_screen.dart';
import 'package:frontend/features/job_matching/providers/jobs_provider.dart';
import 'package:frontend/features/job_matching/screens/matching_jobs_screen.dart';
import 'package:frontend/features/progress_tracking/providers/progress_provider.dart';
import 'package:frontend/features/progress_tracking/screens/progress_tracking_screen.dart';
import 'package:frontend/features/progress_tracking/widgets/monthly_progress_chart.dart';
import 'package:frontend/features/resume_analysis/providers/analysis_provider.dart';
import 'package:frontend/features/resume_upload/providers/resume_provider.dart';
import 'package:frontend/models/job_listing.dart';
import 'package:frontend/models/progress_snapshot.dart';
import 'package:frontend/models/resume_analysis.dart';
import 'package:frontend/repositories/repositories_provider.dart';

class _StubAnalysisNotifier extends AnalysisNotifier {
  _StubAnalysisNotifier(this._value);
  final ResumeAnalysis? _value;
  @override
  Future<ResumeAnalysis?> build() async => _value;
}

class _StubJobsNotifier extends MatchingJobsNotifier {
  _StubJobsNotifier(this._jobs);
  final List<JobListing> _jobs;
  @override
  Future<List<JobListing>> build() async => _jobs;
}

class _StubProgressNotifier extends ProgressNotifier {
  _StubProgressNotifier(this._snapshot);
  final ProgressSnapshot _snapshot;
  @override
  Future<ProgressSnapshot> build() async => _snapshot;
}

Future<void> _tapSidebarItem(WidgetTester tester, String label) async {
  final shell = find.byType(AppShell);
  final sidebarItem = find
      .descendant(of: shell, matching: find.text(label))
      .first;
  final sidebarScrollable = find
      .descendant(of: shell, matching: find.byType(Scrollable))
      .first;

  await tester.scrollUntilVisible(
    sidebarItem,
    180,
    scrollable: sidebarScrollable,
  );
  await tester.tap(sidebarItem);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'shows monthly interview activity without rendering a missing ATS score as zero',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MonthlyProgressChart(
              metrics: [
                MonthlyProgressPoint(
                  monthLabel: 'Dec 2026',
                  averageAtsScore: null,
                  applicationsCount: 1,
                  interviewsCount: 2,
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.text('No ATS scores recorded for these months.'),
        findsOneWidget,
      );
      expect(
        find.text('Dec 2026 · 1 applications · 2 interview evaluations'),
        findsOneWidget,
      );
    },
  );

  group('FileValidator', () {
    test('accepts valid PDF and DOCX files up to 5 MB', () {
      for (final ext in ['pdf', 'docx']) {
        final result = FileValidator.validateResumeFile(
          fileName: 'candidate_resume.$ext',
          sizeBytes: AppConstants.maxResumeSizeBytes,
        );
        expect(result.isValid, isTrue);
        expect(result.extension, ext);
      }
    });

    test('rejects unsupported extensions and files over 5 MB', () {
      final unsupportedDoc = FileValidator.validateResumeFile(
        fileName: 'resume.doc',
        sizeBytes: 1024,
      );
      expect(unsupportedDoc.isValid, isFalse);
      expect(unsupportedDoc.errorMessage, contains('PDF and DOCX'));

      final badExt = FileValidator.validateResumeFile(
        fileName: 'notes.txt',
        sizeBytes: 1024,
      );
      expect(badExt.isValid, isFalse);
      expect(badExt.errorMessage, contains('Unsupported'));

      final oversized = FileValidator.validateResumeFile(
        fileName: 'resume.pdf',
        sizeBytes: AppConstants.maxResumeSizeBytes + 1,
      );
      expect(oversized.isValid, isFalse);
      expect(oversized.errorMessage, contains('5 MB'));
    });
  });

  group('CareerPortalApp Navigation & Responsive UI', () {
    testWidgets(
      'validates auth form, toggles mode, and navigates across modules on desktop',
      (tester) async {
        tester.view.physicalSize = const Size(1400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              storageServiceProvider.overrideWithValue(StorageService()),
            ],
            child: const CareerPortalApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Welcome back'), findsOneWidget);

        await tester.tap(find.text('Sign In to Portal'));
        await tester.pumpAndSettle();
        expect(find.text('Email address is required'), findsOneWidget);
        expect(find.text('Password is required'), findsOneWidget);

        await tester.tap(find.text('Sign Up'));
        await tester.pumpAndSettle();
        expect(find.text('Create your account'), findsOneWidget);
        expect(find.text('Confirm Password'), findsOneWidget);

        await tester.tap(
          find.text('Explore Portal Workspace Without Signing In'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Total Resumes'), findsOneWidget);
        expect(find.text('No AI Resume Analysis Yet'), findsOneWidget);

        await tester.tap(find.text('Upload Resume').first);
        await tester.pumpAndSettle();
        expect(find.text('Upload Your Resume'), findsOneWidget);

        final container = ProviderScope.containerOf(
          tester.element(find.text('Upload Your Resume')),
        );
        container
            .read(resumeUploadProvider.notifier)
            .selectFile(fileName: 'sample.pdf', sizeBytes: 2048);
        await tester.pumpAndSettle();
        expect(find.text('sample.pdf'), findsOneWidget);

        await tester.tap(find.byTooltip('Remove selected file'));
        await tester.pumpAndSettle();
        expect(find.text('sample.pdf'), findsNothing);

        await _tapSidebarItem(tester, 'Matching Jobs');
        expect(find.text('No Matching Jobs Available'), findsOneWidget);

        await _tapSidebarItem(tester, 'Interview Prep');
        expect(find.text('Interview Questions'), findsOneWidget);
        await tester.tap(find.text('Resume Builder'));
        await tester.pumpAndSettle();
        expect(find.text('Resume Builder Form'), findsOneWidget);

        await _tapSidebarItem(tester, 'Track Progress');
        expect(find.text('No Progress History Recorded Yet'), findsOneWidget);

        await _tapSidebarItem(tester, 'Profile');
        expect(find.text('Sign In to Load Your Profile'), findsOneWidget);

        await _tapSidebarItem(tester, 'Settings');
        expect(find.text('Backend API Configuration'), findsOneWidget);
      },
    );

    testWidgets('renders mobile bottom navigation bar on narrow viewports', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 840);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(StorageService()),
          ],
          child: const CareerPortalApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text('Explore Portal Workspace Without Signing In'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Dashboard'), findsWidgets);
    });

    testWidgets(
      'renders API-supplied analysis, jobs, and progress data without hardcoded stubs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final testAnalysis = ResumeAnalysis(
          id: 'a-1',
          resumeId: 'r-1',
          resumeFileName: 'cv.pdf',
          analyzedAt: DateTime(2026, 12, 1),
          overallAtsScore: 84,
          technicalSkillsScore: 88,
          experienceMatchScore: 80,
          formattingScore: 90,
          keywordDensityScore: 78,
          matchedSkills: const [
            SkillAssessment(name: 'Flutter', proficiencyScore: 92),
          ],
          missingKeywords: const ['CI/CD'],
          strengths: const [
            AnalysisInsight(
              title: 'Clear Architecture',
              description: 'Strong modular engineering history.',
              impact: 'High',
            ),
          ],
          areasToImprove: const [
            AnalysisInsight(
              title: 'Quantify Outcomes',
              description: 'Add latency or adoption metrics.',
              impact: 'Medium',
            ),
          ],
          optimizationSuggestions: const ['Include deployment metrics.'],
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('analysis-provider-scope'),
            overrides: [
              analysisProvider.overrideWith(
                () => _StubAnalysisNotifier(testAnalysis),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: AnalysisResultsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('84%'), findsOneWidget);
        expect(find.text('CI/CD'), findsOneWidget);
        await tester.tap(find.text('Skills'));
        await tester.pumpAndSettle();
        expect(find.text('Technical Skills Assessment Chart'), findsOneWidget);

        await tester.tap(find.text('Strengths'));
        await tester.pumpAndSettle();
        expect(find.text('Clear Architecture'), findsOneWidget);

        await tester.tap(find.text('Areas to Improve'));
        await tester.pumpAndSettle();
        expect(find.text('Quantify Outcomes'), findsOneWidget);

        final testJobs = [
          const JobListing(
            id: 'j-1',
            title: 'Mobile Engineer',
            companyName: 'Acme Corp',
            location: 'Remote',
            jobType: 'Full-Time',
            description: 'Build Flutter apps.',
            requiredSkills: ['Flutter', 'Dart'],
            matchPercentage: 91,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('jobs-provider-scope'),
            overrides: [
              matchingJobsProvider.overrideWith(
                () => _StubJobsNotifier(testJobs),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: MatchingJobsScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mobile Engineer'), findsOneWidget);
        expect(find.text('91% Match'), findsOneWidget);

        final testProgress = ProgressSnapshot(
          monthlyMetrics: const [
            MonthlyProgressPoint(
              monthLabel: 'Nov',
              averageAtsScore: 74,
              applicationsCount: 2,
              interviewsCount: 1,
            ),
            MonthlyProgressPoint(
              monthLabel: 'Dec',
              averageAtsScore: 84,
              applicationsCount: 3,
              interviewsCount: 2,
            ),
          ],
          careerMilestones: const [
            CareerMilestone(
              label: 'ATS Readiness',
              progress: 0.84,
              detail: 'Target 85%+',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('progress-provider-scope'),
            overrides: [
              progressProvider.overrideWith(
                () => _StubProgressNotifier(testProgress),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: ProgressTrackingScreen()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Monthly Career Progress Chart'), findsOneWidget);
        expect(find.text('ATS Readiness'), findsOneWidget);
      },
    );
  });
}
