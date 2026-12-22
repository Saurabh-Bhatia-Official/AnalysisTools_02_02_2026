import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/job_matching/providers/jobs_provider.dart';
import 'package:frontend/features/job_matching/screens/saved_applied_jobs_screen.dart';
import 'package:frontend/models/job_application.dart';
import 'package:frontend/models/job_listing.dart';

const _application = JobApplication(
  id: '91',
  status: 'APPLIED',
  job: JobListing(
    id: '42',
    title: 'Flutter Engineer',
    companyName: 'Career Portal',
    location: 'Remote',
    jobType: 'Full time',
    description: 'Build applications.',
    requiredSkills: ['Flutter'],
    matchPercentage: 70,
  ),
);

class _StubMatchingJobsNotifier extends MatchingJobsNotifier {
  _StubMatchingJobsNotifier(this.calls);

  final List<String> calls;

  @override
  Future<List<JobListing>> build() async => const [];

  @override
  Future<String?> withdrawApplication(String applicationId) async {
    calls.add(applicationId);
    return null;
  }
}

void main() {
  testWidgets('asks before withdrawal and calls the API action once', (
    tester,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myApplicationsProvider.overrideWith((ref) async => [_application]),
          matchingJobsProvider.overrideWith(
            () => _StubMatchingJobsNotifier(calls),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SavedAppliedJobsScreen(showApplied: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Withdraw Application'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    expect(find.text('Withdraw application?'), findsOneWidget);

    await tester.tap(find.text('Confirm Withdrawal'));
    await tester.pumpAndSettle();

    expect(calls, ['91']);
    expect(find.text('Application withdrawn successfully.'), findsOneWidget);
  });

  testWidgets('cancel leaves the application unchanged', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myApplicationsProvider.overrideWith((ref) async => [_application]),
          matchingJobsProvider.overrideWith(
            () => _StubMatchingJobsNotifier(calls),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SavedAppliedJobsScreen(showApplied: true)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Withdraw Application'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep Application'));
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
    expect(find.text('Applied'), findsOneWidget);
  });
}
