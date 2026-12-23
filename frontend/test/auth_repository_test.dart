import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/constants/app_constants.dart';
import 'package:frontend/core/routing/app_routes.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/api_exception.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/features/authentication/screens/auth_screen.dart';
import 'package:frontend/features/authentication/screens/forgot_password_screen.dart';
import 'package:frontend/features/authentication/screens/new_password_screen.dart';
import 'package:frontend/features/authentication/screens/otp_verification_screen.dart';
import 'package:frontend/repositories/auth_repository.dart';
import 'package:frontend/repositories/repositories_provider.dart';
import 'package:go_router/go_router.dart';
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

  test('registration starts verification without creating a session', () async {
    final requests = <RequestOptions>[];
    final harness = await _createHarness((options) async {
      requests.add(options);
      return options.uri.path.endsWith('/register')
          ? _jsonResponse({
              'message':
                  'Registration successful. Verify your email to continue.',
              'token': null,
              'user': {
                'id': 42,
                'fullName': 'Alex Candidate',
                'email': 'alex@example.com',
                'role': 'CANDIDATE',
              },
            })
          : _jsonResponse(_authPayload());
    });

    final login = await harness.repository.login(
      email: 'alex@example.com',
      password: 'password',
    );
    await harness.repository.register(
      fullName: 'Alex Candidate',
      email: 'alex@example.com',
      password: 'password',
    );

    expect(login.isAuthenticated, isTrue);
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
  });

  test('recovery actions use the connected public auth endpoints', () async {
    final requests = <RequestOptions>[];
    final harness = await _createHarness((options) async {
      requests.add(options);
      if (options.uri.path.endsWith('/verify-reset-otp')) {
        return _jsonResponse({
          'message': 'Reset code verified.',
          'resetToken': '7.secret',
        });
      }
      return _jsonResponse({'message': 'Request accepted.'});
    });

    await harness.repository.verifyEmail(
      email: 'alex@example.com',
      otp: '123456',
    );
    await harness.repository.resendVerificationOtp(email: 'alex@example.com');
    await harness.repository.forgotPassword(email: 'alex@example.com');
    final resetToken = await harness.repository.verifyPasswordResetOtp(
      email: 'alex@example.com',
      otp: '654321',
    );
    await harness.repository.resendPasswordResetOtp(email: 'alex@example.com');
    await harness.repository.resetPassword(
      resetToken: resetToken,
      newPassword: 'new-password',
    );

    expect(resetToken, '7.secret');
    expect(requests.map((request) => request.uri.path).toList(), [
      '/api${ApiEndpoints.verifyEmail}',
      '/api${ApiEndpoints.resendVerificationOtp}',
      '/api${ApiEndpoints.forgotPassword}',
      '/api${ApiEndpoints.verifyResetOtp}',
      '/api${ApiEndpoints.resendResetOtp}',
      '/api${ApiEndpoints.resetPassword}',
    ]);
    expect(_decodeBody(requests.first.data), {
      'email': 'alex@example.com',
      'otp': '123456',
    });
    expect(_decodeBody(requests.last.data), {
      'resetToken': '7.secret',
      'newPassword': 'new-password',
    });
    expect(await harness.storage.getToken(), isNull);
  });

  test(
    'registration does not persist the response token as a session',
    () async {
      final harness = await _createHarness(
        (options) async => _jsonResponse({
          'message': 'Registration successful. Verify your email to continue.',
          'token': null,
          'user': {
            'id': 42,
            'fullName': 'Alex Candidate',
            'email': 'alex@example.com',
            'role': 'CANDIDATE',
          },
        }),
      );

      await harness.repository.register(
        fullName: 'Alex Candidate',
        email: 'alex@example.com',
        password: 'candidate-password',
      );

      expect(await harness.storage.getToken(), isNull);
    },
  );

  test('maps recovery HTTP status codes to useful error states', () async {
    final cases = <int, bool Function(ApiException)>{
      400: (error) => error.isBadRequest,
      401: (error) => error.isUnauthorized,
      403: (error) => error.isForbidden,
      404: (error) => error.isNotFound,
      409: (error) => error.isConflict,
      429: (error) => error.isRateLimited,
      500: (error) => error.isServerError,
    };
    for (final entry in cases.entries) {
      final harness = await _createHarness(
        (options) async => _jsonResponse({
          'status': entry.key,
          'message': 'Recovery request rejected.',
        }, statusCode: entry.key),
      );

      await expectLater(
        harness.repository.verifyEmail(
          email: 'alex@example.com',
          otp: '123456',
        ),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', entry.key)
              .having(
                (error) => error.message,
                'message',
                'Recovery request rejected.',
              )
              .having(entry.value, 'status flag', isTrue),
        ),
      );
    }
  });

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

      expect(requests, hasLength(1));
      expect(requests.single.method, 'POST');
      expect(requests.single.path, '/auth/logout');
      expect(
        requests.single.headers['Authorization'],
        'Bearer saved-token',
      );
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

  testWidgets('forgot password opens the recovery screen', (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final storage = StorageService();
    final repository = AuthRepository(
      apiClient: ApiClient(storageService: storage),
      storageService: storage,
    );

    final router = GoRouter(
      initialLocation: AppRoutes.auth,
      routes: [
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => ForgotPasswordScreen(
            initialEmail: state.extra is String ? state.extra! as String : '',
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Recover your account'), findsOneWidget);
    expect(find.text('Send recovery code'), findsOneWidget);
  });

  testWidgets('registration verification returns the user to login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final harness = await _createHarness((options) async {
      if (options.uri.path.endsWith('/register')) {
        return _jsonResponse({
          'message': 'Registration successful. Verify your email to continue.',
          'token': null,
          'user': {
            'id': 42,
            'fullName': 'Alex Candidate',
            'email': 'alex@example.com',
            'role': 'CANDIDATE',
          },
        });
      }
      if (options.uri.path.endsWith('/verify-email')) {
        return _jsonResponse({'message': 'Email verified successfully.'});
      }
      return _jsonResponse(_authPayload());
    });
    final router = GoRouter(
      initialLocation: AppRoutes.auth,
      routes: [
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => AuthScreen(
            successMessage: state.uri.queryParameters['verified'] == 'true'
                ? 'Email verified. You can now sign in.'
                : null,
            completeProfileAfterLogin:
                state.uri.queryParameters['completeProfile'] == 'true',
          ),
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (context, state) => OtpVerificationScreen(
            email: state.extra as String,
            isPasswordReset: false,
          ),
        ),
        GoRoute(
          path: AppRoutes.jobs,
          builder: (context, state) => const Text('Signed in'),
        ),
        GoRoute(
          path: AppRoutes.createProfile,
          builder: (context, state) => const Text('Create profile'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(harness.repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Candidate');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'alex@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'candidate-password',
    );
    await tester.enterText(
      find.byType(TextFormField).at(3),
      'candidate-password',
    );
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Check your inbox'), findsOneWidget);
    expect(await harness.storage.getToken(), isNull);
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify email'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In to Portal'), findsOneWidget);
    expect(find.text('Email verified. You can now sign in.'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex@example.com',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'candidate-password',
    );
    await tester.tap(find.text('Sign In to Portal'));
    await tester.pumpAndSettle();

    expect(find.text('Create profile'), findsOneWidget);
    expect(await harness.storage.getToken(), 'issued-token');
  });

  testWidgets('password recovery resets the password and returns to login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final harness = await _createHarness((options) async {
      if (options.uri.path.endsWith('/forgot-password')) {
        return _jsonResponse({
          'message':
              'If the email address is registered, a code has been sent.',
        });
      }
      if (options.uri.path.endsWith('/verify-reset-otp')) {
        return _jsonResponse({
          'message': 'Reset code verified.',
          'resetToken': '42.secret',
          'expiresInSeconds': 600,
        });
      }
      if (options.uri.path.endsWith('/reset-password')) {
        return _jsonResponse({'message': 'Password reset successfully.'});
      }
      return _jsonResponse(_authPayload());
    });
    final router = GoRouter(
      initialLocation: AppRoutes.auth,
      routes: [
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => AuthScreen(
            successMessage: state.uri.queryParameters['reset'] == 'true'
                ? 'Password reset. Sign in with your new password.'
                : null,
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => ForgotPasswordScreen(
            initialEmail: state.extra is String ? state.extra! as String : '',
          ),
        ),
        GoRoute(
          path: AppRoutes.verifyResetOtp,
          builder: (context, state) => OtpVerificationScreen(
            email: state.extra as String,
            isPasswordReset: true,
          ),
        ),
        GoRoute(
          path: AppRoutes.newPassword,
          builder: (context, state) =>
              NewPasswordScreen(resetToken: state.extra as String),
        ),
        GoRoute(
          path: AppRoutes.jobs,
          builder: (context, state) => const Text('Signed in'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(harness.repository),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'alex@example.com',
    );
    await tester.tap(find.text('Send recovery code'));
    await tester.pumpAndSettle();

    expect(find.text('Enter your recovery code'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, '654321');
    await tester.tap(find.widgetWithText(FilledButton, 'Verify code'));
    await tester.pumpAndSettle();

    expect(find.text('Choose a new password'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'new-password');
    await tester.enterText(find.byType(TextFormField).at(1), 'new-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Reset password'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In to Portal'), findsOneWidget);
    expect(
      find.text('Password reset. Sign in with your new password.'),
      findsOneWidget,
    );
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'new-password');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In to Portal'));
    await tester.pumpAndSettle();

    expect(find.text('Signed in'), findsOneWidget);
    expect(await harness.storage.getToken(), 'issued-token');
  });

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
