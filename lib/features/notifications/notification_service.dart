import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background messages are handled automatically by FCM on Android
  debugPrint('Background FCM message: ${message.messageId}');
}

class NotificationService {
  static final _messaging = FirebaseMessaging.instance;
  static const _topic = 'schedule_updates';

  static Future<void> init() async {
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    }

    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (!kIsWeb) {
      await _messaging.subscribeToTopic(_topic);
    }

    FirebaseMessaging.onMessage.listen((message) {
      debugPrint('Foreground FCM: ${message.notification?.title}');
    });
  }

  // Gọi mỗi khi user thay đổi danh sách group đã chọn
  static Future<void> updateGroupTopics(Set<String> selectedGroupIds) async {
    if (kIsWeb) return;
    // Unsubscribe tất cả group topics hiện tại không còn trong danh sách
    // Subscribe các group topics mới
    for (final id in selectedGroupIds) {
      await _messaging.subscribeToTopic('group_$id');
    }
  }
}
