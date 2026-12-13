import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/config/app_brand.dart';
import '../../../core/utils/request_id.dart';

const pushEnabled = bool.fromEnvironment('PUSH_ENABLED', defaultValue: false);

/// Public app identifiers only. ADC/APNs private credentials belong on the server.
Future<void> initializePushFirebase() async {
  if (Firebase.apps.isNotEmpty) return;
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  if ([appId, apiKey, projectId, senderId].every((value) => value.isNotEmpty)) {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        appId: appId,
        apiKey: apiKey,
        projectId: projectId,
        messagingSenderId: senderId,
        iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
      ),
    );
  } else {
    await Firebase.initializeApp();
  }
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessage(RemoteMessage message) async {
  if (!pushEnabled) return;
  await initializePushFirebase();
  // Visible notification payloads are displayed by the OS. Do not display again.
  // Data-only messages deliberately do not fabricate background execution guarantees.
}

enum PushAvailability { disabled, initializing, denied, ready, unavailable }

abstract interface class PushGateway {
  Stream<Map<String, dynamic>> get foreground;
  Stream<Map<String, dynamic>> get opened;
  Stream<String> get tokenChanges;
  String get platform;
  Future<bool> initialize();
  Future<bool> permission();
  Future<String?> token();
  Future<Map<String, dynamic>?> initialMessage();
  Future<void> show(Map<String, dynamic> data);
  Future<void> clear();
  Future<void> dispose();
}

class FirebasePushGateway implements PushGateway {
  final _foreground = StreamController<Map<String, dynamic>>.broadcast();
  final _opened = StreamController<Map<String, dynamic>>.broadcast();
  final _tokens = StreamController<String>.broadcast();
  final _local = FlutterLocalNotificationsPlugin();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _initialized = false;
  @override
  Stream<Map<String, dynamic>> get foreground => _foreground.stream;
  @override
  Stream<Map<String, dynamic>> get opened => _opened.stream;
  @override
  Stream<String> get tokenChanges => _tokens.stream;
  @override
  String get platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
  @override
  Future<bool> initialize() async {
    await initializePushFirebase();
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessage);
    await FirebaseMessaging.instance.setAutoInitEnabled(true);
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        try {
          final data = jsonDecode(payload);
          if (data is Map<String, dynamic>) _opened.add(data);
        } on FormatException {
          _opened.add(
            {},
          ); // Safe inbox fallback; no raw route strings are accepted.
        }
      },
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'antam_updates',
            'Cập nhật từ phòng khám',
            description: 'Thông báo lịch khám và hành trình khám',
            importance: Importance.high,
          ),
        );
    // iOS foreground is displayed by our local notification, not both mechanisms.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: false,
          badge: false,
          sound: false,
        );
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen(
        (message) => _foreground.add(message.data),
      ),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _opened.add(message.data),
      ),
    );
    _subscriptions.add(
      FirebaseMessaging.instance.onTokenRefresh.listen(_tokens.add),
    );
    _initialized = true;
    return permission();
  }

  @override
  Future<bool> permission() async {
    final permission = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return permission.authorizationStatus == AuthorizationStatus.authorized ||
        permission.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> token() async {
    if (platform == 'ios' &&
        await FirebaseMessaging.instance.getAPNSToken() == null) {
      return null;
    }
    return FirebaseMessaging.instance.getToken();
  }

  @override
  Future<Map<String, dynamic>?> initialMessage() async {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) return initial.data;
    final local = await _local.getNotificationAppLaunchDetails();
    final payload = local?.notificationResponse?.payload;
    if (local?.didNotificationLaunchApp == true && payload != null) {
      try {
        final data = jsonDecode(payload);
        if (data is Map<String, dynamic>) return data;
      } on FormatException {
        return {};
      }
    }
    return null;
  }

  @override
  Future<void> show(Map<String, dynamic> data) async {
    // A stable numeric ID and notificationId suppress duplicate foreground renders.
    final id = (data['notificationId'] as String? ?? '').codeUnits.fold(
      0,
      (value, unit) => (value * 31 + unit) & 0x7fffffff,
    );
    await _local.show(
      id: id,
      title: AppBrand.name,
      body: 'Bạn có cập nhật mới từ phòng khám. Mở ứng dụng để xem.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'antam_updates',
          'Cập nhật từ phòng khám',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_notification',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  @override
  Future<void> clear() async {
    if (!_initialized) return;
    await _local.cancelAll();
    await FirebaseMessaging.instance.deleteToken();
  }

  @override
  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _foreground.close();
    await _opened.close();
    await _tokens.close();
  }
}

abstract interface class InstallationStorage {
  Future<String?> read();
  Future<void> write(String id);
}

class SecureInstallationStorage implements InstallationStorage {
  final _storage = const FlutterSecureStorage();
  @override
  Future<String?> read() => _storage.read(key: 'antam.push.installation.v1');
  @override
  Future<void> write(String id) =>
      _storage.write(key: 'antam.push.installation.v1', value: id);
}

String newInstallationId() => newRequestId();
