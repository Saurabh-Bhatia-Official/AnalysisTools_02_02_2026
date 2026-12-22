import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/features/job_matching/providers/jobs_provider.dart';
import 'package:frontend/features/job_matching/screens/application_history_screen.dart';
import 'package:frontend/models/application_history_entry.dart';
import 'package:frontend/models/job_application.dart';
import 'package:frontend/models/job_listing.dart';

const _application = JobApplication(
  id: '91',
  status: 'UNDER_REVIEW',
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

void main() {
  testWidgets('shows status, actor, timestamp and resume version history', (
    tester,
  ) async {
    final changedAt = DateTime(2026, 12, 22, 10);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationHistoryProvider('91').overrideWith(
            (ref) async => [
              ApplicationHistoryEntry(
                id: '1',
                applicationId: '91',
                previousStatus: 'APPLIED',
                newStatus: 'UNDER_REVIEW',
                changedByName: 'Alex Admin',
                changedByRole: 'ADMIN',
                changedAt: changedAt,
                resumeVersionId: '31',
                resumeUploadedAt: DateTime(2026, 12, 20),
              ),
            ],
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: ApplicationHistoryScreen(
              applicationId: '91',
              application: _application,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Application History'), findsOneWidget);
    expect(find.text('Applied → Under Review'), findsOneWidget);
    expect(find.textContaining('Alex Admin · ADMIN'), findsOneWidget);
    expect(find.textContaining('Resume version #31'), findsOneWidget);
  });

  testWidgets('shows an empty state when history has no records', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationHistoryProvider('91').overrideWith((ref) async => []),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ApplicationHistoryScreen(applicationId: '91')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No history yet'), findsOneWidget);
  });

  testWidgets('shows retry UI when history loading fails', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          applicationHistoryProvider('91').overrideWith((ref) async {
            throw StateError('History unavailable');
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(body: ApplicationHistoryScreen(applicationId: '91')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('History unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
