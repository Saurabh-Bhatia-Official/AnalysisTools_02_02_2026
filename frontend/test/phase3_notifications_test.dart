import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/authentication/providers/auth_provider.dart';
import 'package:frontend/features/notifications/screens/notification_center_screen.dart';
import 'package:frontend/models/auth_session.dart';
import 'package:frontend/models/user_profile.dart';
import 'package:frontend/repositories/notification_repository.dart';
import 'package:frontend/repositories/repositories_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

typedef _Handler = ResponseBody Function(RequestOptions options);

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
  final _Handler handler;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

Future<(ApiClient, _Adapter)> _api(_Handler handler) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await StorageService.create(
    secureTokenStore: InMemorySecureTokenStore(),
  );
  final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
  final adapter = _Adapter(handler);
  dio.httpClientAdapter = adapter;
  return (ApiClient(storageService: storage, dio: dio), adapter);
}

ResponseBody _json(Object value) => ResponseBody.fromString(
  jsonEncode(value),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _SignedInAuth extends AuthNotifier {
  @override
  Future<AuthSession> build() async => const AuthSession(
    token: 'candidate-token',
    user: UserProfile(
      id: '2',
      fullName: 'Test Candidate',
      email: 'candidate@example.com',
      role: 'CANDIDATE',
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'marks status notification read and opens its application history',
    (tester) async {
      var isRead = false;
      final (api, adapter) = await _api((request) {
        if (request.path == '/notifications/unread-count') {
          return _json({'unreadCount': isRead ? 0 : 1});
        }
        if (request.path == '/notifications/devices' &&
            request.method == 'GET') {
          return _json([]);
        }
        if (request.path == '/notifications' && request.method == 'GET') {
          return _json({
            'items': [
              {
                'id': 8,
                'title': 'Application status updated',
                'message': 'Your application changed to UNDER_REVIEW.',
                'type': 'APPLICATION_STATUS',
                'relatedEntityType': 'APPLICATION',
                'relatedEntityId': 42,
                'read': isRead,
                'createdAt': '2026-12-22T10:00:00',
              },
            ],
            'page': 0,
            'size': 20,
            'totalElements': 1,
            'totalPages': 1,
            'hasNext': false,
          });
        }
        if (request.path == '/notifications/8/read' &&
            request.method == 'PATCH') {
          isRead = true;
          return _json({'id': 8, 'read': true});
        }
        throw StateError(
          'Unexpected request: ${request.method} ${request.path}',
        );
      });

      final router = GoRouter(
        initialLocation: '/notifications',
        routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, _) => const NotificationCenterScreen(),
          ),
          GoRoute(
            path: '/applications/:applicationId/history',
            builder: (_, state) => Text(
              'Application #${state.pathParameters['applicationId']} history',
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(_SignedInAuth.new),
            notificationRepositoryProvider.overrideWithValue(
              NotificationRepository(api),
            ),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Application status updated'), findsOneWidget);
      await tester.tap(find.text('Application status updated'));
      await tester.pumpAndSettle();

      expect(find.text('Application #42 history'), findsOneWidget);
      expect(
        adapter.requests.any(
          (request) =>
              request.path == '/notifications/8/read' &&
              request.method == 'PATCH',
        ),
        isTrue,
      );
      router.dispose();
    },
  );
}
