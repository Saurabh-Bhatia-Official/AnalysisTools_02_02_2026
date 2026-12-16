import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/app_constants.dart';

void main() {
  test('normalizes a development API URL and removes its trailing slash', () {
    expect(
      AppConstants.normalizeApiBaseUrl(
        'http://localhost:8080/api/',
        production: false,
      ),
      'http://localhost:8080/api',
    );
  });

  test('production API URLs require HTTPS and reject embedded credentials', () {
    expect(
      () => AppConstants.normalizeApiBaseUrl(
        'http://portal.example.test/api',
        production: true,
      ),
      throwsFormatException,
    );
    expect(
      () => AppConstants.normalizeApiBaseUrl(
        'https://user:password@portal.example.test/api',
        production: true,
      ),
      throwsFormatException,
    );
    expect(
      AppConstants.normalizeApiBaseUrl(
        'https://portal.example.test/api/',
        production: true,
      ),
      'https://portal.example.test/api',
    );
  });
}
