import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/api_exception.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/authentication/providers/auth_provider.dart';
import 'package:frontend/features/dashboard/providers/dashboard_provider.dart';
import 'package:frontend/features/dashboard/screens/admin_dashboard_screen.dart';
import 'package:frontend/models/auth_session.dart';
import 'package:frontend/models/dashboard_stats.dart';
import 'package:frontend/models/user_profile.dart';
import 'package:frontend/repositories/repositories_provider.dart';

class _FnAdapter implements HttpClientAdapter {
  _FnAdapter(this._handler);
  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

class _AdminAuth extends AuthNotifier {
  @override
  Future<AuthSession> build() async => const AuthSession(
    token: 'admin-token',
    user: UserProfile(
      id: '1',
      fullName: 'Portal Admin',
      email: 'admin@example.com',
      role: 'ADMIN',
    ),
  );
}

void main() {
  test('DashboardStats parses candidate and admin analytics fields', () {
    final stats = DashboardStats.fromJson({
      'totalUsers': 12,
      'activeUsers': 10,
      'suspendedUsers': 2,
      'totalCandidates': 10,
      'totalAdmins': 2,
      'totalJobs': 9,
      'draftJobs': 2,
      'publishedJobs': 5,
      'pausedJobs': 1,
      'closedJobs': 1,
      'activeJobs': 5,
      'approvedJobs': 6,
      'rejectedJobs': 1,
      'deactivatedJobs': 1,
      'suspendedJobs': 1,
      'totalApplications': 8,
      'pendingApplications': 2,
      'shortlistedApplications': 3,
      'acceptedApplications': 1,
      'rejectedApplications': 1,
      'withdrawnApplications': 1,
      'totalAnalyses': 4,
      'aiAssistedApplications': 3,
      'directApplications': 5,
      'aiAnalysisAdoptionRate': 37.5,
      'filterFrom': '2026-12-01',
      'filterTo': '2026-12-23',
      'recentActivity': [
        {
          'type': 'SAVED_JOB',
          'entityId': 42,
          'title': 'Flutter Engineer',
          'detail': 'Saved job at Acme',
          'occurredAt': '2026-12-22T10:00:00',
        },
      ],
    });

    expect(stats.suspendedUsers, 2);
    expect(stats.totalAdmins, 2);
    expect(stats.draftJobs, 2);
    expect(stats.approvedJobs, 6);
    expect(stats.aiAnalysisAdoptionRate, 37.5);
    expect(stats.recentActivity.single.type, 'SAVED_JOB');
    expect(stats.recentActivity.single.entityId, '42');
  });

  test('ApiClient parses Retry-After header on HTTP 429', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/api'));
    dio.httpClientAdapter = _FnAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode({'message': 'Too many requests.'}),
        429,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
          'retry-after': ['45'],
        },
      );
    });
    final client = ApiClient(storageService: StorageService(), dio: dio);

    await expectLater(
      () => client.post('/auth/login', data: {'email': 'a@b.com', 'password': 'x'}),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
            .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 45),
      ),
    );
  });

  test('ApiClient fires onSessionExpired when 401 has no refresh token', () async {
    final storage = StorageService();
    await storage.saveToken('expired-token');
    var expiredCalls = 0;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/api'));
    dio.httpClientAdapter = _FnAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode({'message': 'Unauthorized'}),
        401,
        headers: {Headers.contentTypeHeader: ['application/json']},
      );
    });
    final client = ApiClient(
      storageService: storage,
      dio: dio,
      onSessionExpired: () => expiredCalls++,
    );

    await expectLater(
      () => client.get('/auth/me'),
      throwsA(isA<ApiException>().having((e) => e.isUnauthorized, '401', isTrue)),
    );
    expect(expiredCalls, 1);
    expect(await storage.getToken(), isNull);
  });

  testWidgets('AdminDashboardScreen renders KPI cards, filters, and charts', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const stats = DashboardStats(
      totalUsers: 20,
      activeUsers: 18,
      suspendedUsers: 2,
      totalCandidates: 17,
      totalAdmins: 3,
      totalJobs: 10,
      activeJobs: 7,
      publishedJobs: 7,
      draftJobs: 2,
      closedJobs: 1,
      approvedJobs: 8,
      rejectedJobs: 1,
      deactivatedJobs: 1,
      totalApplications: 15,
      pendingApplications: 4,
      shortlistedApplications: 5,
      acceptedApplications: 3,
      rejectedApplications: 2,
      withdrawnApplications: 1,
      totalAnalyses: 9,
      aiAssistedApplications: 6,
      directApplications: 9,
      aiAnalysisAdoptionRate: 40.0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_AdminAuth.new),
          adminDashboardProvider.overrideWith((ref) async => stats),
          storageServiceProvider.overrideWithValue(StorageService()),
        ],
        child: const MaterialApp(home: Scaffold(body: AdminDashboardScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin analytics'), findsOneWidget);
    expect(find.text('All time'), findsOneWidget);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Suspended users'), findsOneWidget);
    expect(find.text('Application status distribution'), findsOneWidget);
    expect(find.text('Job moderation status'), findsOneWidget);
    expect(find.text('40.0% AI-assisted adoption'), findsOneWidget);
  });
}
