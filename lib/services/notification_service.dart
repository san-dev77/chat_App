import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Handler pour les notifications en arrière-plan
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('📩 Message en arrière-plan: ${message.notification?.title}');
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;

  // Initialiser les notifications
  Future<void> initialize() async {
    // Demander la permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('✅ Permission notifications accordée');
    } else {
      print('❌ Permission notifications refusée');
      return;
    }

    // Configurer le handler en arrière-plan
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Initialiser les notifications locales (pour Android)
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Créer un canal de notification pour Android
    const channel = AndroidNotificationChannel(
      'chat_messages',
      'Messages de chat',
      description: 'Notifications pour les nouveaux messages',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Récupérer le token FCM
    _fcmToken = await _messaging.getToken();
    print('🔑 FCM Token: $_fcmToken');

    // Écouter les rafraîchissements du token
    _messaging.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;
      print('🔄 Nouveau token: $newToken');
    });

    // Gérer les notifications quand l'app est au premier plan
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Gérer le tap sur une notification quand l'app est en arrière-plan
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Vérifier si l'app a été ouverte par une notification
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }
  }

  // Gérer les messages au premier plan
  void _handleForegroundMessage(RemoteMessage message) {
    print('📬 Message reçu: ${message.notification?.title}');

    final notification = message.notification;
    if (notification != null) {
      _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'chat_messages',
            'Messages de chat',
            channelDescription: 'Notifications pour les nouveaux messages',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: message.data['conversationId'],
      );
    }
  }

  // Gérer le tap sur une notification
  void _handleNotificationTap(RemoteMessage message) {
    print('👆 Notification tappée: ${message.data}');
    // TODO: Navigator vers la conversation
  }

  void _onNotificationTap(NotificationResponse response) {
    print('👆 Notification locale tappée: ${response.payload}');
    // TODO: Navigator vers la conversation
  }

  // Sauvegarder le token FCM dans Firestore
  Future<void> saveTokenToDatabase(String userId) async {
    if (_fcmToken == null) return;

    await _firestore.collection('users').doc(userId).update({
      'fcmToken': _fcmToken,
      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
    });

    print('💾 Token FCM sauvegardé pour l\'utilisateur $userId');
  }

  // Envoyer une notification à un utilisateur
  Future<void> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return;

      final userData = userDoc.data();
      final fcmToken = userData?['fcmToken'];

      if (fcmToken == null) {
        print('❌ Aucun token FCM pour l\'utilisateur $userId');
        return;
      }

      // Note: Pour envoyer via serveur, il faut utiliser Firebase Functions
      // ou un backend. Ici on prépare juste les données.
      print('📤 Notification préparée pour: $title');
    } catch (e) {
      print('❌ Erreur envoi notification: $e');
    }
  }

  String? get fcmToken => _fcmToken;
}

