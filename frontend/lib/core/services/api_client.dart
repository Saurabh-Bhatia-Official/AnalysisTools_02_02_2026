import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_exception.dart';
import 'storage_service.dart';

/// Shared HTTP client configured with auth token injection and uniform errors.
class ApiClient {
  static final RegExp _providerHttpFailurePattern = RegExp(
    r'\b(Gemini|OpenAI|Claude|Groq|Ollama)\s+API\s+returned\s+HTTP\s+(\d{3})\b',
    caseSensitive: false,
  );

  ApiClient({
    required StorageService storageService,
    Dio? dio,
    this.onSessionExpired,
  }) : _storage = storageService,
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: storageService.getApiBaseUrl(),
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 15),
              sendTimeout: const Duration(seconds: 30),
              headers: const {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            options.baseUrl = _storage.getApiBaseUrl();
            final hasRequestAuthorization = options.headers.keys.any(
              (key) => key.toLowerCase() == 'authorization',
            );
            if (hasRequestAuthorization) {
              handler.next(options);
              return;
            }

            final token = await _storage.getToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            } else {
              options.headers.removeWhere(
                (key, _) => key.toLowerCase() == 'authorization',
              );
            }
            handler.next(options);
          } catch (error, stackTrace) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: error,
                stackTrace: stackTrace,
              ),
            );
          }
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          final isAuthFlowPath =
              request.path.endsWith('/auth/refresh') ||
              request.path.endsWith('/auth/login') ||
              request.path.endsWith('/auth/register') ||
              request.path.endsWith('/auth/logout') ||
              request.path.endsWith('/auth/verify-email') ||
              request.path.endsWith('/auth/resend-verification-otp') ||
              request.path.endsWith('/auth/forgot-password') ||
              request.path.endsWith('/auth/verify-reset-otp') ||
              request.path.endsWith('/auth/resend-reset-otp') ||
              request.path.endsWith('/auth/reset-password');
          if (error.response?.statusCode != 401 ||
              request.extra['authRefreshRetried'] == true ||
              isAuthFlowPath) {
            if (error.response?.statusCode == 401 &&
                request.extra['authRefreshRetried'] == true &&
                !isAuthFlowPath) {
              await _storage.clearSession();
              onSessionExpired?.call();
            }
            handler.next(error);
            return;
          }
          final refreshToken = await _storage.getRefreshToken();
          if (refreshToken == null || refreshToken.isEmpty) {
            final existingToken = await _storage.getToken();
            if (existingToken != null && existingToken.isNotEmpty) {
              await _storage.clearSession();
              onSessionExpired?.call();
            }
            handler.next(error);
            return;
          }
          final newAccessToken = await _refreshAccessToken(refreshToken);
          if (newAccessToken == null) {
            onSessionExpired?.call();
            handler.next(error);
            return;
          }
          request.extra['authRefreshRetried'] = true;
          request.headers['Authorization'] = 'Bearer $newAccessToken';
          try {
            handler.resolve(await _dio.fetch<dynamic>(request));
          } on DioException catch (retryError) {
            handler.next(retryError);
          }
        },
      ),
    );
  }

  final StorageService _storage;
  final Dio _dio;
  final void Function()? onSessionExpired;
  Future<String?>? _refreshInProgress;

  String get baseUrl => _storage.getApiBaseUrl();

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    String? authToken,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        options: _authorizationOptions(authToken),
      );
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<Uint8List> download(String path, {String? authToken}) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: _authorizationOptions(
          authToken,
          responseType: ResponseType.bytes,
        ),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException(message: 'The downloaded resume is empty.');
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? authToken,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: _authorizationOptions(authToken),
      );
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Options? _authorizationOptions(
    String? authToken, {
    ResponseType? responseType,
  }) {
    final trimmedToken = authToken?.trim();
    if (trimmedToken == null || trimmedToken.isEmpty) {
      return responseType == null ? null : Options(responseType: responseType);
    }

    return Options(
      responseType: responseType,
      headers: {'Authorization': 'Bearer $trimmedToken'},
    );
  }

  Future<String?> _refreshAccessToken(String refreshToken) async {
    final pending = _refreshInProgress;
    if (pending != null) return pending;
    final future = () async {
      final refreshDio = Dio(BaseOptions(
        baseUrl: _storage.getApiBaseUrl(),
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
      ));
      try {
        final response = await refreshDio.post<dynamic>(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
        );
        if (response.data is! Map<String, dynamic>) return null;
        final data = response.data as Map<String, dynamic>;
        final accessToken = (data['token'] ?? data['accessToken'])?.toString();
        final rotatedRefreshToken = data['refreshToken']?.toString();
        if (accessToken == null || accessToken.isEmpty ||
            rotatedRefreshToken == null || rotatedRefreshToken.isEmpty) {
          await _storage.clearSession();
          return null;
        }
        await _storage.saveToken(accessToken);
        await _storage.saveRefreshToken(rotatedRefreshToken);
        return accessToken;
      } on DioException catch (error) {
        if (error.response?.statusCode == 401 ||
            error.response?.statusCode == 400) {
          await _storage.clearSession();
        }
        return null;
      } finally {
        refreshDio.close(force: true);
      }
    }();
    _refreshInProgress = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshInProgress, future)) _refreshInProgress = null;
    }
  }

  Future<dynamic> put(String path, {Object? data}) async {
    try {
      final response = await _dio.put<dynamic>(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<dynamic> patch(String path, {Object? data}) async {
    try {
      final response = await _dio.patch<dynamic>(path, data: data);
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _dio.delete<dynamic>(path);
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<dynamic> uploadMultipart(
    String path, {
    required String fileName,
    String? filePath,
    Uint8List? bytes,
    String fieldName = 'file',
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final MultipartFile multipartFile;
      if (bytes != null) {
        multipartFile = MultipartFile.fromBytes(bytes, filename: fileName);
      } else if (filePath != null) {
        multipartFile = await MultipartFile.fromFile(
          filePath,
          filename: fileName,
        );
      } else {
        throw const ApiException(message: 'No file data provided for upload.');
      }

      final formData = FormData.fromMap({fieldName: multipartFile});
      final response = await _dio.post<dynamic>(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
        onSendProgress: onSendProgress,
      );
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  ApiException _mapDioError(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;

    final serverMessages = <String>[];
    if (data is Map<String, dynamic>) {
      for (final key in ['message', 'detail', 'error']) {
        final value = data[key]?.toString().trim();
        if (value != null && value.isNotEmpty) {
          serverMessages.add(value);
        }
      }
    } else if (data is String && data.trim().isNotEmpty) {
      serverMessages.add(data.trim());
    }
    final serverMessage = serverMessages.cast<String?>().firstWhere(
      (message) =>
          message != null && _providerHttpFailurePattern.hasMatch(message),
      orElse: () => serverMessages.isEmpty ? null : serverMessages.first,
    );

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return ApiException(
        message:
            'Unable to reach the Career Portal API at $baseUrl. '
            'Check that the backend server is running or update the endpoint in Settings.',
        statusCode: statusCode,
        isNetworkError: true,
      );
    }

    if (statusCode == 401) {
      return ApiException(
        message: serverMessage ?? 'Authentication required. Please sign in.',
        statusCode: statusCode,
        isUnauthorized: true,
      );
    }

    if (statusCode == 400) {
      return ApiException(
        message: serverMessage ?? 'The request could not be validated.',
        statusCode: statusCode,
        isBadRequest: true,
      );
    }

    if (statusCode == 403) {
      return ApiException(
        message: serverMessage ?? 'You do not have permission to do this.',
        statusCode: statusCode,
        isForbidden: true,
      );
    }

    if (statusCode == 404) {
      return ApiException(
        message:
            serverMessage ?? 'The requested account or code was not found.',
        statusCode: statusCode,
        isNotFound: true,
      );
    }

    if (statusCode == 409) {
      return ApiException(
        message:
            serverMessage ??
            'This request conflicts with the current account state.',
        statusCode: statusCode,
        isConflict: true,
      );
    }

    if (statusCode == 429) {
      final retryAfterHeader = error.response?.headers.value('retry-after');
      final retryAfterSeconds = int.tryParse(retryAfterHeader?.trim() ?? '');
      return ApiException(
        message:
            serverMessage ??
            'Too many requests. Wait a moment, then try again.',
        statusCode: statusCode,
        retryAfterSeconds: retryAfterSeconds,
        isRateLimited: true,
      );
    }

    if (statusCode != null && statusCode >= 500 && statusCode != 502) {
      return ApiException(
        message: serverMessage ?? 'The server could not complete the request.',
        statusCode: statusCode,
        isServerError: true,
      );
    }

    final providerFailure = statusCode == 502
        ? _providerFailureFrom(data, serverMessage)
        : null;
    if (providerFailure != null) {
      final provider = _providerDisplayName(providerFailure.provider);
      final providerStatusCode = providerFailure.statusCode;
      final isTemporary = providerStatusCode == 429 ||
          providerStatusCode == 500 || providerStatusCode == 502 ||
          providerStatusCode == 503;
      final isRetryable = isTemporary && (providerFailure.retryable ?? true);
      final message = switch (providerStatusCode) {
        401 || 403 =>
          '$provider rejected the configured API key. Check its permissions in AI Provider settings.',
        400 =>
          '$provider rejected the analysis request. Check the selected model and request settings.',
        429 =>
          '$provider is temporarily rate-limited (HTTP 429). Wait a moment, then retry.',
        503 =>
          '$provider is temporarily unavailable due to high demand (HTTP 503). Please retry shortly.',
        500 || 502 =>
          '$provider is temporarily unavailable (HTTP $providerStatusCode). Please retry shortly.',
        _ =>
          '$provider returned an error (HTTP $providerStatusCode). Check provider status and settings.',
      };
      return ApiException(
        message: message,
        statusCode: statusCode,
        isRetryable: isRetryable,
      );
    }

    return ApiException(
      message:
          serverMessage ?? error.message ?? 'Unexpected API request error.',
      statusCode: statusCode,
    );
  }

  ({String provider, int statusCode, bool? retryable})? _providerFailureFrom(
    dynamic data,
    String? serverMessage,
  ) {
    if (data is Map<String, dynamic>) {
      final provider = data['provider']?.toString();
      final providerStatusCode = int.tryParse(
        data['providerStatusCode']?.toString() ?? '',
      );
      if (provider != null && providerStatusCode != null) {
        return (
          provider: provider,
          statusCode: providerStatusCode,
          retryable: data['retryable'] is bool
              ? data['retryable'] as bool
              : null,
        );
      }
    }

    if (serverMessage == null) return null;
    final match = _providerHttpFailurePattern.firstMatch(serverMessage);
    if (match == null) return null;
    return (
      provider: match.group(1)!,
      statusCode: int.parse(match.group(2)!),
      retryable: null,
    );
  }

  String _providerDisplayName(String provider) {
    return switch (provider.toLowerCase()) {
      'gemini' => 'Gemini',
      'openai' => 'OpenAI',
      'claude' => 'Claude',
      'groq' || 'meta_llama' => 'Llama (Groq)',
      'ollama' => 'Ollama (local)',
      _ => 'AI provider',
    };
  }
}
