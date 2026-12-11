import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'api_exception.dart';
import 'storage_service.dart';

/// Shared HTTP client configured with auth token injection and uniform errors.
class ApiClient {
  ApiClient({required StorageService storageService, Dio? dio})
    : _storage = storageService,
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
        onRequest: (options, handler) {
          options.baseUrl = _storage.getApiBaseUrl();
          final token = _storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }
          handler.next(options);
        },
      ),
    );
  }

  final StorageService _storage;
  final Dio _dio;

  String get baseUrl => _storage.getApiBaseUrl();

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
    }
  }

  Future<dynamic> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return response.data;
    } on DioException catch (e) {
      throw _mapDioError(e);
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

    String? serverMessage;
    if (data is Map<String, dynamic>) {
      serverMessage =
          data['message']?.toString() ??
          data['error']?.toString() ??
          data['detail']?.toString();
    } else if (data is String && data.trim().isNotEmpty) {
      serverMessage = data.trim();
    }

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

    return ApiException(
      message: serverMessage ?? error.message ?? 'Unexpected API request error.',
      statusCode: statusCode,
    );
  }
}
