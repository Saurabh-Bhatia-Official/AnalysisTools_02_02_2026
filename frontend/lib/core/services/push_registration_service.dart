import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../repositories/notification_repository.dart';

class PushNotificationPayload {
  const PushNotificationPayload({
    this.title,
    this.body,
    this.relatedEntityType,
    this.relatedEntityId,
  });

  final String? title;
  final String? body;
  final String? relatedEntityType;
  final String? relatedEntityId;

  factory PushNotificationPayload.fromRemoteMessage(RemoteMessage message) {
    final relatedType = message.data['relatedEntityType']?.toString().trim();
    final relatedId = message.data['relatedEntityId']?.toString().trim();
    return PushNotificationPayload(
      title: message.notification?.title,
      body: message.notification?.body,
      relatedEntityType:
          (relatedType == null || relatedType.isEmpty) ? null : relatedType,
      relatedEntityId:
          (relatedId == null || relatedId.isEmpty) ? null : relatedId,
    );
  }
}

class PushRegistrationService {
  PushRegistrationService(this._notifications);
  final NotificationRepository _notifications;

  static const _apiKey = String.fromEnvironment('FIREBASE_WEB_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const _messagingSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const _authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const _storageBucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const _webVapidKey = String.fromEnvironment('FIREBASE_WEB_VAPID_KEY');

  String? _registeredToken;
  String? _registeredDeviceId;
  bool _listenersStarted = false;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMessageSub;
  StreamSubscription<RemoteMessage>? _messageOpenedSub;

  bool get isPlatformSupported =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  String get _platformCode => kIsWeb
      ? 'WEB'
      : defaultTargetPlatform == TargetPlatform.iOS
      ? 'IOS'
      : 'ANDROID';

  Future<bool> _ensureFirebaseInitialized() async {
    if (!isPlatformSupported) return false;
    if (Firebase.apps.isNotEmpty) return true;
    if (kIsWeb) {
      if (_apiKey.isEmpty ||
          _appId.isEmpty ||
          _messagingSenderId.isEmpty ||
          _projectId.isEmpty) {
        return false;
      }
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: _apiKey,
          appId: _appId,
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          authDomain: _authDomain.isEmpty ? null : _authDomain,
          storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
        ),
      );
      return true;
    }
    await Firebase.initializeApp();
    return true;
  }

  Future<void> registerCurrentDevice() async {
    if (!isPlatformSupported) {
      throw StateError(
        'Push notifications are supported on Web, Android, and iOS. '
        'In-app notifications remain available on this device.',
      );
    }
    final initialized = await _ensureFirebaseInitialized();
    if (!initialized) {
      throw StateError(
        'Firebase push options are not configured for this build.',
      );
    }
    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (permission.authorizationStatus == AuthorizationStatus.denied) {
      throw StateError(
        'Push notification permission was denied in device settings.',
      );
    }
    final token = await messaging.getToken(
      vapidKey: kIsWeb && _webVapidKey.isNotEmpty ? _webVapidKey : null,
    );
    if (token == null || token.isEmpty) {
      throw StateError('Firebase did not provide a device push token.');
    }
    await _registerTokenWithBackend(token);
    _attachTokenRefreshListener(messaging);
  }

  Future<void> startListening({
    void Function(PushNotificationPayload payload)? onForegroundMessage,
    void Function(PushNotificationPayload payload)? onNotificationTap,
  }) async {
    if (_listenersStarted || !isPlatformSupported) return;
    bool initialized;
    try {
      initialized = await _ensureFirebaseInitialized();
    } catch (_) {
      return;
    }
    if (!initialized) return;

    _listenersStarted = true;
    final messaging = FirebaseMessaging.instance;
    _attachTokenRefreshListener(messaging);

    _foregroundMessageSub = FirebaseMessaging.onMessage.listen((message) {
      onForegroundMessage?.call(
        PushNotificationPayload.fromRemoteMessage(message),
      );
    });
    _messageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onNotificationTap?.call(
        PushNotificationPayload.fromRemoteMessage(message),
      );
    });

    try {
      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        onNotificationTap?.call(
          PushNotificationPayload.fromRemoteMessage(initialMessage),
        );
      }
    } catch (_) {
      // Ignore if the platform does not support initial messages.
    }
  }

  Future<void> unregisterCurrentDevice() async {
    final token = _registeredToken;
    final deviceId = _registeredDeviceId;
    _registeredToken = null;
    _registeredDeviceId = null;
    stopListening();
    try {
      if (token != null && token.isNotEmpty) {
        await _notifications.unregisterDeviceByToken(token);
      } else if (deviceId != null && deviceId.isNotEmpty) {
        await _notifications.unregisterDevice(deviceId);
      }
    } catch (_) {
      // Best-effort cleanup during logout.
    }
  }

  void stopListening() {
    _listenersStarted = false;
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    _foregroundMessageSub?.cancel();
    _foregroundMessageSub = null;
    _messageOpenedSub?.cancel();
    _messageOpenedSub = null;
  }

  Future<void> _registerTokenWithBackend(String token) async {
    final response = await _notifications.registerDevice(
      token: token,
      platform: _platformCode,
    );
    _registeredToken = token;
    _registeredDeviceId = response['id']?.toString();
  }

  void _attachTokenRefreshListener(FirebaseMessaging messaging) {
    if (_tokenRefreshSub != null) return;
    _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
      if (newToken.isEmpty) return;
      try {
        await _registerTokenWithBackend(newToken);
      } catch (_) {
        // Ignore transient refresh failures; next login/enable will retry.
      }
    });
  }
}
