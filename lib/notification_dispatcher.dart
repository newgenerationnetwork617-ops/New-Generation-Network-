import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'push_notification_service.dart';

/// Best-effort server dispatch. A push delivery failure must never undo
/// a successfully saved community message or published ministry item.
class NotificationDispatcher {
  static Future<void> send(String type, dynamic recordId) async {
    final id = recordId?.toString() ?? '';
    if (id.isEmpty) return;

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'send-push-notification',
        body: {
          'type': type,
          'record_id': id,
          'exclude_installation_id':
              await PushNotificationService.instance.installationId,
        },
      );
      debugPrint('NGN push dispatch ($type): ${response.status}');
    } catch (error) {
      debugPrint('NGN push dispatch failed ($type): $error');
    }
  }
}
