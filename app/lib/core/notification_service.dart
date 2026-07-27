import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'constants.dart';

const _channelId = 'lavarapido_alertas';

/// Handler em isolate separado — roda com o app fechado/minimizado.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  // Se a mensagem já veio com "notification", o Android mostra sozinho.
  // Se veio só "data", mostramos popup local aqui.
  final title = message.notification?.title ??
      message.data['title']?.toString() ??
      'Pepedo';
  final body =
      message.notification?.body ?? message.data['body']?.toString() ?? '';

  if (message.notification == null && body.isNotEmpty) {
    final plugin = FlutterLocalNotificationsPlugin();
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await plugin.initialize(
      settings: const InitializationSettings(android: androidInit),
    );
    final android = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'Alertas Pepedo',
        importance: Importance.max,
      ),
    );
    await plugin.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Alertas Pepedo',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
        ),
      ),
    );
  }
}

/// Popup na tela + registro FCM para push com app fechado.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _fcmReady = false;
  int _id = 0;

  Future<void> init() async {
    if (_ready) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      ),
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        'Alertas Pepedo',
        description: 'Status da lavagem, lembretes e promoções',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      ),
    );

    await androidPlugin?.requestNotificationsPermission();
    _ready = true;

    await _initFcm();
  }

  Future<void> _initFcm() async {
    try {
      await Firebase.initializeApp();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // App aberto: popup local
      FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'Pepedo';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        showPopup(title: title, body: body);
      });

      _fcmReady = true;
      debugPrint('FCM OK — push com app fechado habilitado (se google-services for real)');
    } catch (e) {
      _fcmReady = false;
      debugPrint('FCM indisponível: $e');
    }
  }

  Future<void> showPopup({
    required String title,
    required String body,
  }) async {
    if (!_ready) await init();
    try {
      await _plugin.show(
        id: _id++,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Alertas Pepedo',
            channelDescription: 'Status da lavagem, lembretes e promoções',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            category: AndroidNotificationCategory.message,
            visibility: NotificationVisibility.public,
            ticker: 'Pepedo',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      debugPrint('NotificationService.showPopup: $e');
    }
  }

  Future<void> show({required String title, required String body}) =>
      showPopup(title: title, body: body);

  Future<void> registerTokenForUser(String userId) async {
    if (!AppConstants.useSupabase) return;

    String? token;
    if (_fcmReady) {
      try {
        token = await FirebaseMessaging.instance.getToken();
        debugPrint('FCM token: $token');
      } catch (e) {
        debugPrint('getToken FCM: $e');
      }
    }

    if (token == null || token.isEmpty) {
      debugPrint('Sem token FCM real — push com app fechado não funciona ainda.');
      return;
    }

    try {
      await Supabase.instance.client.from('device_tokens').upsert({
        'user_id': userId,
        'token': token,
        'plataforma': Platform.isIOS ? 'ios' : 'android',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id,token');
    } catch (e) {
      debugPrint('registerTokenForUser: $e');
    }

    FirebaseMessaging.instance.onTokenRefresh.listen((t) async {
      try {
        await Supabase.instance.client.from('device_tokens').upsert({
          'user_id': userId,
          'token': t,
          'plataforma': Platform.isIOS ? 'ios' : 'android',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id,token');
      } catch (_) {}
    });
  }

  Future<void> requestRemotePush({
    required String userId,
    required String title,
    required String body,
  }) async {
    if (!AppConstants.useSupabase) return;
    try {
      await Supabase.instance.client.functions.invoke(
        'send-push',
        body: {
          'user_id': userId,
          'title': title,
          'body': body,
        },
      );
    } catch (e) {
      debugPrint('requestRemotePush: $e');
    }
  }
}
