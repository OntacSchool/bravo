import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/repositories/task_repository.dart';

class FcmHandler {
  FcmHandler(this._ref);

  final Ref _ref;
  static String? _pendingDeepLink;

  static String? consumePendingDeepLink() {
    final link = _pendingDeepLink;
    _pendingDeepLink = null;
    return link;
  }

  Future<void> initialize() async {
    final messaging = FirebaseMessaging.instance;

    // Request permission (iOS)
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] Permission: ${settings.authorizationStatus}');

    // Register token with backend
    final token = await messaging.getToken();
    if (token != null) {
      await _registerToken(token);
    }

    // Token refresh
    messaging.onTokenRefresh.listen(_registerToken);

    // Foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // App opened from notification (background)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);

    // App launched from terminated state
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      _handleOpenedMessage(initial);
    }
  }

  Future<void> _registerToken(String token) async {
    try {
      await _ref.read(taskRepositoryProvider).updateFcmToken(token);
      debugPrint('[FCM] Token registered');
    } catch (e) {
      debugPrint('[FCM] Token registration failed: $e');
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('[FCM] Foreground: ${message.data}');
    // Show in-app notification banner (can use SnackBar or overlay)
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final taskId = message.data['task_id'];
    if (taskId != null) {
      _pendingDeepLink = '/tasks/$taskId';
    }
  }
}

final fcmHandlerProvider = Provider<FcmHandler>(
  (ref) => FcmHandler(ref),
);
