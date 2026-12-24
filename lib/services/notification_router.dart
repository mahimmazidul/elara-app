import 'package:flutter/foundation.dart';
import '../data/date_keys.dart';

/// The confirmed destinations for Elara's notification payloads.
enum NotificationDestination { today, calendar }

class NotificationRequest {
  const NotificationRequest(this.destination, this.date);

  final NotificationDestination destination;
  final DateTime date;

  @override
  bool operator ==(Object other) =>
      other is NotificationRequest &&
      other.destination == destination &&
      other.date == date;

  @override
  int get hashCode => Object.hash(destination, date);
}

/// Parses and delivers notification taps. Keeping this separate from the
/// platform plugin makes the destination rules testable without Android.
abstract final class NotificationRouter {
  static final ValueNotifier<NotificationRequest?> request =
      ValueNotifier<NotificationRequest?>(null);

  /// Returns the parsed request, or null for an unknown/malformed payload.
  static NotificationRequest? parse(String? payload) {
    if (payload == null) return null;
    final separator = payload.indexOf(':');
    if (separator <= 0) return null;
    final type = payload.substring(0, separator);
    final key = payload.substring(separator + 1);
    try {
      final date = parseDateKey(key);
      if (dateKey(date) != key) return null;
      return switch (type) {
        'briefing' || 'pms' || 'ovulation' || 'climate' =>
          NotificationRequest(NotificationDestination.today, date),
        'period' => NotificationRequest(NotificationDestination.calendar, date),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  static void handlePayload(String? payload) {
    final parsed = parse(payload);
    if (parsed != null) request.value = parsed;
  }

  /// A root destination consumes the request so a later rebuild cannot send
  /// the user away from the tab she chose next.
  static NotificationRequest? consume() {
    final current = request.value;
    request.value = null;
    return current;
  }

  /// Test isolation; production code should leave the notifier in place.
  @visibleForTesting
  static void reset() => request.value = null;
}
