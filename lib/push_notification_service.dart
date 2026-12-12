import 'dart:async';
import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'in_app_notifications.dart';

/// Handles online push notifications. Supabase remains NGN's backend;
/// Firebase Cloud Messaging is used only for device notification delivery.
@pragma('vm:entry-point')
Future<void> ngnFirebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  static const String _installationIdKey = 'ngn_push_installation_id';

  // Resolve FirebaseMessaging lazily: Firebase.initializeApp() must finish first.
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'ngn_push_notifications',
    'NGN Updates',
    description: 'Community messages, teachings, events and ministry updates',
    importance: Importance.high,
  );

  bool _initialized = false;
  bool _notificationsAuthorized = false;
  String? _currentToken;
  void Function(String route)? onNotificationTap;

  Future<String> get installationId => _getOrCreateInstallationId();

  Future<String> _getOrCreateInstallationId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_installationIdKey);
    if (saved != null && saved.isNotEmpty) return saved;

    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
    await prefs.setString(_installationIdKey, id);
    return id;
  }

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(
      ngnFirebaseMessagingBackgroundHandler,
    );

    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
      onDidReceiveNotificationResponse: (response) {
        final route = response.payload;
        if (route != null && route.isNotEmpty) _dispatchRoute(route);
      },
    );

    final android = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_channel);

    final permission = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    _notificationsAuthorized =
        permission.authorizationStatus == AuthorizationStatus.authorized ||
        permission.authorizationStatus == AuthorizationStatus.provisional;

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      // A shared alert sound handles both realtime and FCM foreground events.
      // Background notifications still use the default system sound.
      sound: false,
    );

    FirebaseMessaging.onMessage.listen((message) {
      unawaited(InAppNotificationService.instance.playAlert());
      unawaited(_showForegroundNotification(message));
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
    _messaging.onTokenRefresh.listen((token) {
      _currentToken = token;
      if (_notificationsAuthorized) unawaited(_registerToken(token));
    });

    Supabase.instance.client.auth.onAuthStateChange.listen((state) {
      if (state.session != null &&
          _currentToken != null &&
          _notificationsAuthorized) {
        unawaited(_registerToken(_currentToken!));
      }
    });

    if (_notificationsAuthorized) {
      _currentToken = await _messaging.getToken();
      if (_currentToken != null) await _registerToken(_currentToken!);
    }

    _initialized = true;
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _handleNotificationTap(initialMessage);
  }

  Future<void> _registerToken(String token) async {
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null || token.length < 20) return;
    try {
      await Supabase.instance.client.functions.invoke(
        'register-push-token',
        body: {
          'installation_id': await _getOrCreateInstallationId(),
          'device_token': token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        },
      );
    } catch (error) {
      debugPrint('NGN push-token registration failed: $error');
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _localNotifications.show(
      id: message.messageId?.hashCode ?? message.hashCode,
      title: notification.title ?? 'New Generation Network',
      body: notification.body ?? 'You have a new update.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'ngn_push_notifications',
          'NGN Updates',
          channelDescription:
              'Community messages, teachings, events and ministry updates',
          importance: Importance.high,
          priority: Priority.high,
          playSound: false,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(presentSound: false),
      ),
      payload: message.data['route']?.toString(),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    final route = message.data['route']?.toString();
    if (route != null && route.isNotEmpty) _dispatchRoute(route);
  }

  void _dispatchRoute(String route) {
    onNotificationTap?.call(route);
  }

  Future<String?> getDeviceToken() async {
    if (!_initialized) await initialize();
    if (_currentToken != null) return _currentToken;
    return _messaging.getToken();
  }
}
