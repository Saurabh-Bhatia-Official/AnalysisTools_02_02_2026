import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/job_matching/providers/jobs_provider.dart';
import 'package:frontend/features/job_matching/screens/job_details_screen.dart';
import 'package:frontend/features/resume_upload/providers/resume_provider.dart';
import 'package:frontend/models/job_listing.dart';
import 'package:frontend/models/resume_document.dart';

class _StubMatchingJobsNotifier extends MatchingJobsNotifier {
  @override
  Future<List<JobListing>> build() async => const [];

  @override
  Future<String?> apply(String jobId, {String? resumeId}) async => null;
}

class _EmptyResumesNotifier extends ResumesNotifier {
  @override
  Future<List<ResumeDocument>> build() async => const [];
}

const _job = JobListing(
  id: 'job-1',
  title: 'Java Developer',
  companyName: 'TCS',
  location: 'Pune',
  jobType: 'Full time',
  description: 'Build and maintain Java applications.',
  requiredSkills: ['Java', 'Spring Boot'],
  matchPercentage: 92,
);

void main() {
  testWidgets(
    'shows job requirements and both optional analysis and apply paths',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: JobDetailsScreen(job: _job)),
          ),
        ),
      );

      expect(find.text('Java Developer'), findsOneWidget);
      expect(find.text('Requirements'), findsOneWidget);
      expect(find.text('Spring Boot'), findsOneWidget);
      expect(find.text('Apply Directly'), findsOneWidget);
      expect(find.text('Analyze Resume (Optional)'), findsOneWidget);
    },
  );

  testWidgets('supports applying directly without running resume analysis', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          matchingJobsProvider.overrideWith(_StubMatchingJobsNotifier.new),
<<<<<<< Updated upstream
=======
          resumesProvider.overrideWith(_EmptyResumesNotifier.new),
          jobDetailsProvider('job-1').overrideWith((ref) async => _job),
          similarJobsProvider('job-1').overrideWith((ref) async => const []),
>>>>>>> Stashed changes
        ],
        child: const MaterialApp(
          home: Scaffold(body: JobDetailsScreen(job: _job)),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Apply Directly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Directly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm application submission'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();

    expect(find.text('Applied'), findsOneWidget);
    expect(
      find.text('Application submitted for Java Developer.'),
      findsOneWidget,
    );
  });
}
