import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/api_exception.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/authentication/screens/auth_screen.dart';
import 'package:frontend/repositories/auth_repository.dart';
import 'package:frontend/repositories/repositories_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

typedef _ResponseHandler = Future<ResponseBody> Function(
  RequestOptions options,
);

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this._handle);

  final _ResponseHandler _handle;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return _handle(options);
  }

  @override
  void close({bool force = false}) {}
}

class _Harness {
  const _Harness(this.storage, this.repository);

  final StorageService storage;
  final AuthRepository repository;
}

Future<_Harness> _createHarness(
  _ResponseHandler handler, {
  Map<String, Object> initialPreferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final storage = await StorageService.create(
    secureTokenStore: InMemorySecureTokenStore(),
  );
  final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
  dio.httpClientAdapter = _CallbackAdapter(handler);
  final repository = AuthRepository(
    apiClient: ApiClient(storageService: storage, dio: dio),
    storageService: storage,
  );
  return _Harness(storage, repository);
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

dynamic _decodeBody(Object? body) => body is String ? jsonDecode(body) : body;

Map<String, dynamic> _authPayload() => {
  'message': 'Authenticated',
  'token': 'issued-token',
  'user': {
    'id': 42,
    'fullName': 'Alex Candidate',
    'email': 'alex@example.com',
    'role': 'CANDIDATE',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'login and registration preserve their existing API contracts',
    () async {
      final requests = <RequestOptions>[];
      final harness = await _createHarness((options) async {
        requests.add(options);
        return _jsonResponse(_authPayload());
      });

      final login = await harness.repository.login(
        email: 'alex@example.com',
        password: 'password',
      );
      final registration = await harness.repository.register(
        fullName: 'Alex Candidate',
        email: 'alex@example.com',
        password: 'password',
      );

      expect(login.isAuthenticated, isTrue);
      expect(registration.isAuthenticated, isTrue);
      expect(requests[0].method, 'POST');
      expect(requests[0].uri.path, '/api${ApiEndpoints.login}');
      expect(_decodeBody(requests[0].data), {
        'email': 'alex@example.com',
        'password': 'password',
      });
      expect(requests[1].method, 'POST');
      expect(requests[1].uri.path, '/api${ApiEndpoints.register}');
      expect(_decodeBody(requests[1].data), {
        'name': 'Alex Candidate',
        'email': 'alex@example.com',
        'password': 'password',
      });
      expect(await harness.storage.getToken(), 'issued-token');
    },
  );

  test('health check calls the public backend route', () async {
    RequestOptions? request;
    final harness = await _createHarness((options) async {
      request = options;
      return _jsonResponse({'status': 'UP'});
    });

    expect(await harness.repository.checkHealth(), isTrue);
    expect(request?.method, 'GET');
    expect(request?.uri.path, '/api${ApiEndpoints.health}');
  });

  test('health check rejects an unexpected success payload', () async {
    final harness = await _createHarness(
      (options) async => _jsonResponse({'healthy': true}),
    );

    await expectLater(
      harness.repository.checkHealth(),
      throwsA(isA<FormatException>()),
    );
  });

  test(
    'restores a persisted session using the current-user endpoint',
    () async {
      RequestOptions? request;
      SharedPreferences.setMockInitialValues({
        AppConstants.tokenKey: 'persisted-token',
        AppConstants.refreshTokenKey: 'refresh-token',
      });
      final restartedStorage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final dio = Dio(BaseOptions(baseUrl: restartedStorage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        request = options;
        return _jsonResponse({
          'id': 42,
          'fullName': 'Alex Candidate',
          'email': 'alex@example.com',
          'role': 'CANDIDATE',
        });
      });
      final restartedRepository = AuthRepository(
        apiClient: ApiClient(storageService: restartedStorage, dio: dio),
        storageService: restartedStorage,
      );

      final session = await restartedRepository.restoreSession();

      expect(request?.method, 'GET');
      expect(request?.uri.path, '/api${ApiEndpoints.currentUser}');
      expect(request?.headers['Authorization'], 'Bearer persisted-token');
      expect(session.token, 'persisted-token');
      expect(session.refreshToken, 'refresh-token');
      expect(session.user?.id, '42');
      expect(session.isAuthenticated, isTrue);
    },
  );

  test('clears a persisted session when the backend returns 401', () async {
    final harness = await _createHarness(
      (options) async =>
          _jsonResponse({'detail': 'Authentication required'}, statusCode: 401),
      initialPreferences: {AppConstants.tokenKey: 'expired-token'},
    );

    final session = await harness.repository.restoreSession();

    expect(session.isAuthenticated, isFalse);
    expect(await harness.storage.getToken(), isNull);
  });

  test('migrates legacy tokens from preferences into secure storage', () async {
    SharedPreferences.setMockInitialValues({
      AppConstants.tokenKey: 'legacy-token',
      AppConstants.refreshTokenKey: 'legacy-refresh-token',
    });
    final secureStore = InMemorySecureTokenStore();
    final storage = await StorageService.create(secureTokenStore: secureStore);
    final preferences = await SharedPreferences.getInstance();

    expect(await storage.getToken(), 'legacy-token');
    expect(await storage.getRefreshToken(), 'legacy-refresh-token');
    expect(preferences.containsKey(AppConstants.tokenKey), isFalse);
    expect(preferences.containsKey(AppConstants.refreshTokenKey), isFalse);

    final restartedStorage = await StorageService.create(
      secureTokenStore: secureStore,
    );
    expect(await restartedStorage.getToken(), 'legacy-token');
  });

  test(
    'logout clears local credentials without calling a backend route',
    () async {
      final requests = <RequestOptions>[];
      final harness = await _createHarness(
        (options) async {
          requests.add(options);
          return _jsonResponse({});
        },
        initialPreferences: {
          AppConstants.tokenKey: 'saved-token',
          AppConstants.refreshTokenKey: 'saved-refresh-token',
          AppConstants.guestPreviewKey: true,
        },
      );

      await harness.repository.logout();

      expect(requests, isEmpty);
      expect(await harness.storage.getToken(), isNull);
      expect(await harness.storage.getRefreshToken(), isNull);
      expect(harness.storage.getGuestPreviewMode(), isFalse);
    },
  );

  test(
    'rejects malformed login responses instead of returning an empty session',
    () async {
      final harness = await _createHarness(
        (options) async => _jsonResponse({'message': 'ok'}),
      );

      await expectLater(
        harness.repository.login(
          email: 'alex@example.com',
          password: 'password',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(await harness.storage.getToken(), isNull);
    },
  );

  test(
    'rejects malformed registration responses with a format error',
    () async {
      final harness = await _createHarness(
        (options) async => _jsonResponse({
          'token': {'unexpected': 'object'},
          'user': {
            'id': 42,
            'fullName': 'Alex Candidate',
            'email': 'alex@example.com',
            'role': 'CANDIDATE',
          },
        }),
      );

      await expectLater(
        harness.repository.register(
          fullName: 'Alex Candidate',
          email: 'alex@example.com',
          password: 'password',
        ),
        throwsA(isA<FormatException>()),
      );
      expect(await harness.storage.getToken(), isNull);
    },
  );

  test(
    'maps standardized forbidden responses without losing the message',
    () async {
      final harness = await _createHarness(
        (options) async => _jsonResponse({
          'status': 403,
          'error': 'Forbidden',
          'message': 'You cannot access this candidate profile.',
        }, statusCode: 403),
      );

      await expectLater(
        harness.repository.login(
          email: 'alex@example.com',
          password: 'password',
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 403)
              .having((error) => error.isForbidden, 'isForbidden', isTrue)
              .having(
                (error) => error.message,
                'message',
                'You cannot access this candidate profile.',
              ),
        ),
      );
    },
  );

  test('propagates network errors and retains the persisted token', () async {
    final harness = await _createHarness(
      (options) async => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
      initialPreferences: {AppConstants.tokenKey: 'saved-token'},
    );

    await expectLater(
      harness.repository.restoreSession(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.isNetworkError,
          'isNetworkError',
          isTrue,
        ),
      ),
    );
    expect(await harness.storage.getToken(), 'saved-token');
  });

  testWidgets(
    'unsupported Google and password reset actions are clearly disabled',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final storage = StorageService();
      final repository = AuthRepository(
        apiClient: ApiClient(storageService: storage),
        storageService: storage,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repository)],
          child: const MaterialApp(home: AuthScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final googleButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Google sign-in unavailable'),
      );
      expect(googleButton.onPressed, isNull);

      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('email delivery is not configured'),
        findsOneWidget,
      );
      expect(find.text('Send Reset Link'), findsNothing);
    },
  );

  testWidgets(
    'shows session restoration network errors without clearing token',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final harness = await _createHarness(
        (options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
        initialPreferences: {AppConstants.tokenKey: 'saved-token'},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(harness.repository),
          ],
          child: const MaterialApp(home: AuthScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Unable to restore your session:'),
        findsOneWidget,
      );
      expect(await harness.storage.getToken(), 'saved-token');
    },
  );
}
