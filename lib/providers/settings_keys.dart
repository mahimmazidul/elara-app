class SettingsKeys {
  SettingsKeys._();
  static const String latitude = 'latitude';
  static const String longitude = 'longitude';

  static const String locationLabel = 'location_label';
  static const String themeMode = 'theme_mode';
  static const String notificationEnabled = 'notification_enabled';

  static const String notifyDailyBriefing = 'notify_daily_briefing';
  static const String notifyPmsWarning = 'notify_pms_warning';
  static const String notifyOvulationWindow = 'notify_ovulation_window';
  static const String notifyPeriodStart = 'notify_period_start';
  static const String notifyClimateSpike = 'notify_climate_spike';

  static const String notifyPreviewDetails = 'notify_preview_details';

  static const String cycleMode = 'cycle_mode';
  static const String defaultCycleMode = 'predicting';

  static const String pauseReason = 'pause_reason';
  static const String pauseSince = 'pause_since';

  static const String updatesAutoCheck = 'updates_auto_check';
  static const bool defaultUpdatesAutoCheck = false;

  static const String lastUpdateCheck = 'last_update_check';

  /// Set once the "Stays on this phone" card has been dismissed. The card is a
  /// one-time orientation, not a status readout, so dismissal is remembered
  /// rather than reset on the next launch.
  static const String privacyCardDismissed = 'privacy_card_dismissed';

  static const bool defaultNotifyDailyBriefing = true;
  static const bool defaultNotifyPmsWarning = true;
  static const bool defaultNotifyOvulationWindow = true;
  static const bool defaultNotifyPeriodStart = true;
  static const bool defaultNotifyClimateSpike = false;
  static const bool defaultNotifyPreviewDetails = false;

  static const double defaultLatitude = 23.8103;
  static const double defaultLongitude = 90.4125;
  static const String defaultThemeMode = 'system';
  static const bool defaultNotificationEnabled = true;
}
