import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/services/api_client.dart';
import 'package:frontend/core/services/storage_service.dart';
import 'package:frontend/models/dashboard_stats.dart';
import 'package:frontend/models/endorsement.dart';
import 'package:frontend/models/recruiter_profile.dart';
import 'package:frontend/models/user_preferences.dart';
import 'package:frontend/repositories/notification_repository.dart';
import 'package:frontend/repositories/platform_extensions_repository.dart';
import 'package:frontend/repositories/resume_repository.dart';

class _CaptureAdapter implements HttpClientAdapter {
  _CaptureAdapter(this.handler);
  final ResponseBody Function(RequestOptions options) handler;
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

ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

ApiClient _client(_CaptureAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8080/api'));
  dio.httpClientAdapter = adapter;
  return ApiClient(storageService: StorageService(), dio: dio);
}

void main() {
  test('PlatformExtensionsRepository calls preferences, endorsements, recruiter, and AI models', () async {
    final adapter = _CaptureAdapter((req) {
      if (req.path == '/preferences') {
        return _json({'profilePublic': false, 'showEmail': false, 'allowEndorsements': true, 'emailAlerts': false, 'jobMatchAlerts': true, 'weeklyDigest': true, 'pushEnabled': false});
      }
      if (req.path == '/endorsements') {
        return _json({'id': 5, 'candidateId': 2, 'candidateName': 'Cand', 'authorId': 3, 'authorName': 'Peer', 'authorRole': 'CANDIDATE', 'skill': 'Flutter', 'comment': 'Great!'});
      }
      if (req.path == '/endorsements/me') {
        return _json([{'id': 5, 'candidateId': 2, 'candidateName': 'Cand', 'authorId': 3, 'authorName': 'Peer', 'authorRole': 'CANDIDATE', 'skill': 'Flutter', 'comment': 'Great!'}]);
      }
      if (req.path == '/recruiter/profile') {
        return _json({'id': 1, 'fullName': 'Lead', 'role': 'ADMIN', 'companyName': 'Acme', 'jobsPosted': 3});
      }
      if (req.path == '/ai/models') {
        return _json([{'provider': 'GEMINI', 'displayName': 'Google Gemini', 'requiresApiKey': true, 'userKeyConfigured': false, 'recommendedModels': ['gemini-2.5-flash']}]);
      }
      throw StateError('Unexpected: ${req.method} ${req.path}');
    });

    final repo = PlatformExtensionsRepository(_client(adapter));
    final prefs = await repo.updatePreferences(const UserPreferences(profilePublic: false, weeklyDigest: true));
    expect(prefs.profilePublic, isFalse);
    expect(prefs.weeklyDigest, isTrue);

    final e = await repo.submitEndorsement(candidateId: '2', skill: 'Flutter', comment: 'Great!');
    expect(e, isA<Endorsement>());
    expect((await repo.fetchMyEndorsements()).single.skill, 'Flutter');

    final rp = await repo.fetchMyRecruiterProfile();
    expect(rp, isA<RecruiterProfile>());
    expect(rp.companyName, 'Acme');

    final models = await repo.fetchAiModels(provider: 'GEMINI');
    expect(models.single['provider'], 'GEMINI');
  });

  test('ResumeRepository calls preview, pin, versions, and default endpoints', () async {
    final adapter = _CaptureAdapter((req) {
      if (req.path == '/resumes/default') {
        return _json({'id': 9, 'fileName': 'cv.pdf', 'fileSizeBytes': 123, 'fileType': 'pdf', 'versionNumber': 2, 'defaultResume': true});
      }
      if (req.path == '/resumes/9/preview') {
        return _json({'resumeId': 9, 'fileName': 'cv.pdf', 'fileType': 'pdf', 'versionNumber': 2, 'text': 'Hello CV', 'characterCount': 8, 'truncated': false});
      }
      if (req.path == '/resumes/9/pin') {
        return _json({'id': 1, 'resumeId': 9, 'versionNumber': 2, 'label': 'Acme'});
      }
      if (req.path == '/resumes/pins') {
        return _json([{'id': 1, 'resumeId': 9, 'versionNumber': 2, 'label': 'Acme'}]);
      }
      if (req.path == '/resumes/9/versions') {
        return _json([{'id': 9, 'fileName': 'cv.pdf', 'fileSizeBytes': 123, 'fileType': 'pdf', 'versionNumber': 2, 'defaultResume': true}]);
      }
      throw StateError('Unexpected: ${req.method} ${req.path}');
    });

    final repo = ResumeRepository(_client(adapter));
    expect((await repo.fetchDefaultResume()).id, '9');
    expect((await repo.updateDefaultResume('9')).isDefault, isTrue);
    expect((await repo.previewResumeText('9'))['text'], 'Hello CV');
    expect((await repo.pinResumeVersion('9', label: 'Acme'))['label'], 'Acme');
    expect((await repo.fetchPinnedVersions()).single['resumeId'], 9);
    expect((await repo.fetchResumeVersions('9')).single.versionNumber, 2);
  });

  test('NotificationRepository fetches dispatch status and DashboardStats maps recruiters/companies', () async {
    final adapter = _CaptureAdapter((req) => _json({'emailConfigured': false, 'pushConfigured': false}));
    final notifRepo = NotificationRepository(_client(adapter));
    final status = await notifRepo.fetchDispatchStatus();
    expect(status['emailConfigured'], isFalse);
    expect(status['pushConfigured'], isFalse);

    final stats = DashboardStats.fromJson({
      'totalUsers': 5,
      'totalRecruiters': 2,
      'totalCompanies': 4,
    });
    expect(stats.totalRecruiters, 2);
    expect(stats.totalCompanies, 4);
  });
}
