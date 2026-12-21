import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/authentication/providers/auth_provider.dart';
import 'package:frontend/features/interview_preparation/providers/interview_provider.dart';
import 'package:frontend/features/interview_preparation/screens/interview_prep_screen.dart';
import 'package:frontend/features/resume_analysis/providers/analysis_provider.dart';
import 'package:frontend/features/resume_upload/providers/resume_provider.dart';
import 'package:frontend/models/auth_session.dart';
import 'package:frontend/models/job_listing.dart';
import 'package:frontend/models/resume_document.dart';

class _GuestAuthNotifier extends AuthNotifier {
  @override
  Future<AuthSession> build() async => const AuthSession(isGuestPreview: true);
}

class _EmptyResumesNotifier extends ResumesNotifier {
  @override
  Future<List<ResumeDocument>> build() async => const [];
}

void main() {
  testWidgets('interview setup fits desktop and narrow mobile widths', (
    tester,
  ) async {
    Future<void> pumpAt(Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_GuestAuthNotifier.new),
            aiProviderKeysProvider.overrideWith((ref) async => const []),
            resumesProvider.overrideWith(_EmptyResumesNotifier.new),
            interviewJobsProvider.overrideWith(
              (ref) async => const <JobListing>[],
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: InterviewPrepScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('AI Interview Setup'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    await pumpAt(const Size(1400, 900));
    await pumpAt(const Size(390, 844));

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('career guidance setup uses shared provider controls only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_GuestAuthNotifier.new),
          aiProviderKeysProvider.overrideWith((ref) async => const []),
          resumesProvider.overrideWith(_EmptyResumesNotifier.new),
          interviewJobsProvider.overrideWith(
            (ref) async => const <JobListing>[],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InterviewPrepScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Career Guidance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Career Guidance'));
    await tester.pumpAndSettle();

    expect(find.text('AI Provider Setup'), findsOneWidget);
    expect(find.text('Career goal (optional)'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Published job'), findsNothing);
    expect(find.text('Generate Career Guidance'), findsOneWidget);
    expect(tester.takeException(), isNull);

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('resume builder edits and previews project sections', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_GuestAuthNotifier.new),
          aiProviderKeysProvider.overrideWith((ref) async => const []),
          resumesProvider.overrideWith(_EmptyResumesNotifier.new),
          interviewJobsProvider.overrideWith(
            (ref) async => const <JobListing>[],
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: InterviewPrepScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Resume Builder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume Builder'));
    await tester.pumpAndSettle();

    expect(find.text('Resume Builder Form'), findsOneWidget);
    expect(find.text('Projects (0)'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    await tester.ensureVisible(find.text('Add Project'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Project'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Project Name'),
      'Portfolio API',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Technologies (comma separated)'),
      'Java, PostgreSQL',
    );
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();

    expect(find.text('Projects (1)'), findsOneWidget);
    expect(find.text('Portfolio API'), findsWidgets);
    expect(tester.takeException(), isNull);
    addTearDown(tester.view.resetPhysicalSize);
  });
}
