import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'notification_service.dart';

class NotificationPrivacy {
  const NotificationPrivacy({required this.previewDetails});

  final bool previewDetails;

  static const String redactedTitle = 'Elara';

  static const String redactedBody = 'Open Elara for today\u2019s note.';

  ({String title, String body}) apply({
    required String title,
    required String body,
  }) {
    if (previewDetails) return (title: title, body: body);
    return (title: redactedTitle, body: redactedBody);
  }
}

AndroidNotificationDetails androidDetailsFor({
  required String channelId,
  required String channelName,
}) {
  return AndroidNotificationDetails(
    channelId,
    channelName,
    channelDescription: 'Elara reminders: ${channelName.toLowerCase()}',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,

    icon: NotificationService.notificationIconName,

    visibility: NotificationVisibility.private,
  );
}
