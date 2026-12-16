import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/repositories/resume_repository.dart';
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

Future<ResumeRepository> _repositoryReturning(Object payload) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await StorageService.create(
    secureTokenStore: InMemorySecureTokenStore(),
  );
  final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
  dio.httpClientAdapter = _CallbackAdapter(
    (_) async => ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    ),
  );
  return ResumeRepository(ApiClient(storageService: storage, dio: dio));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'rejects invalid resume list payloads instead of returning an empty list',
    () async {
      final repository = await _repositoryReturning({
        'resumes': ['not-a-resume'],
      });

      await expectLater(
        repository.fetchResumes(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'resume API requests map backend metadata and use matching routes',
    () async {
      SharedPreferences.setMockInitialValues({'auth_token': 'resume-token'});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final requests = <RequestOptions>[];
      final downloadBytes = Uint8List.fromList([1, 2, 3, 4]);
      final resumeJson = {
        'id': 41,
        'fileName': 'candidate.pdf',
        'fileSizeBytes': 4,
        'fileType': 'pdf',
        'uploadedAt': '2026-03-08T10:00:00',
      };
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      dio.httpClientAdapter = _CallbackAdapter((options) async {
        requests.add(options);
        if (options.uri.path.endsWith('/download')) {
          return ResponseBody.fromBytes(
            downloadBytes,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        }

        final response = options.uri.path.endsWith('/history')
            ? [resumeJson]
            : resumeJson;
        return ResponseBody.fromString(
          jsonEncode(response),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });
      final repository = ResumeRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final history = await repository.fetchResumes();
      final uploaded = await repository.uploadResume(
        fileName: 'candidate.pdf',
        bytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      final replaced = await repository.replaceResume(
        resumeId: '41',
        fileName: 'replacement.pdf',
        bytes: Uint8List.fromList([4, 3, 2, 1]),
      );
      await repository.deleteResume('41');
      final downloaded = await repository.downloadResume('41');

      expect(history.single.id, '41');
      expect(history.single.fileSizeBytes, 4);
      expect(history.single.fileType, 'pdf');
      expect(uploaded.fileName, 'candidate.pdf');
      expect(replaced.id, '41');
      expect(downloaded, downloadBytes);

      expect(requests.map((request) => request.method), [
        'GET',
        'POST',
        'POST',
        'DELETE',
        'GET',
      ]);
      expect(requests.map((request) => request.uri.path), [
        '/api${ApiEndpoints.resumes}',
        '/api${ApiEndpoints.uploadResume}',
        '/api${ApiEndpoints.replaceResume('41')}',
        '/api${ApiEndpoints.resumeById('41')}',
        '/api${ApiEndpoints.downloadResume('41')}',
      ]);
      expect(requests[0].headers['Authorization'], 'Bearer resume-token');
      expect((requests[1].data as FormData).files.single.key, 'file');
      expect((requests[2].data as FormData).files.single.key, 'file');
      expect(requests[4].responseType, ResponseType.bytes);
    },
  );
}
