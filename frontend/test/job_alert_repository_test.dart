import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/api_endpoints.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/job_alert.dart';
import 'package:frontend/repositories/job_alert_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/in_memory_secure_token_store.dart';

class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode([
        {
          'id': 3,
          'name': 'Remote Java jobs',
          'keywords': 'Java, backend',
          'jobTitle': 'Engineer',
          'location': 'Remote',
          'jobType': 'Full-time',
          'experienceLevel': 'Mid',
          'skills': ['Java'],
          'active': true,
        },
      ]),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'maps saved alert criteria and requests the candidate alert endpoint',
    () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create(
        secureTokenStore: InMemorySecureTokenStore(),
      );
      final dio = Dio(BaseOptions(baseUrl: storage.getApiBaseUrl()));
      final adapter = _Adapter();
      dio.httpClientAdapter = adapter;
      final repository = JobAlertRepository(
        ApiClient(storageService: storage, dio: dio),
      );

      final alerts = await repository.fetchAll();

      expect(alerts.single.id, '3');
      expect(alerts.single.skills, ['Java']);
      expect(adapter.requests.single.path, ApiEndpoints.jobAlerts);
      expect(adapter.requests.single.method, 'GET');
    },
  );

  test('serializes alert preferences without sending local-only fields', () {
    const alert = JobAlert(
      id: '',
      name: 'Remote Java',
      keywords: ' Java, backend ',
      location: 'Remote',
      skills: ['Java'],
      active: true,
    );

    expect(alert.toJson(), {
      'name': 'Remote Java',
      'keywords': 'Java, backend',
      'jobTitle': null,
      'location': 'Remote',
      'jobType': null,
      'experienceLevel': null,
      'skills': ['Java'],
    });
  });
}
