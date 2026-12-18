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
    // Web, especially iOS Safari, has no working FCM setup. Waiting on
    // requestPermission here blocks runApp and leaves a blank page.
    if (kIsWeb) return;

    try {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Attach before permission/subscribe so a later error cannot drop it.
      FirebaseMessaging.onMessage.listen((message) {
        debugPrint('Foreground FCM: ${message.notification?.title}');
      });

      await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (!await _canSubscribeToTopics()) return;

      await _messaging.subscribeToTopic(_topic);
    } catch (error, stackTrace) {
      debugPrint('NotificationService.init failed: $error\n$stackTrace');
    }
  }

  // Gọi mỗi khi user thay đổi danh sách group đã chọn
  static Future<void> updateGroupTopics(Set<String> selectedGroupIds) async {
    if (kIsWeb) return;
    try {
      if (!await _canSubscribeToTopics()) return;
      // Unsubscribe tất cả group topics hiện tại không còn trong danh sách
      // Subscribe các group topics mới
      for (final id in selectedGroupIds) {
        await _messaging.subscribeToTopic('group_$id');
      }
    } catch (error, stackTrace) {
      debugPrint(
        'NotificationService.updateGroupTopics failed: $error\n$stackTrace',
      );
    }
  }

  // Personal Team iOS builds have no Push entitlement, so getAPNSToken
  // stays null and subscribeToTopic throws or hangs.
  static Future<bool> _canSubscribeToTopics() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;

    final apnsToken = await _messaging.getAPNSToken();
    if (apnsToken != null) return true;

    debugPrint('APNs token is null; skipping FCM topic subscribe');
    return false;
  }
}
