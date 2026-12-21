import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/sub_page.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const NotificationsPage());
  }

  /// Turning the master switch on is the one moment permission is Elara's to
  /// ask for: an explicit act by the user, explained first in the app's own
  /// words, before Android's bare dialog. "Not now" backs out with the switch
  /// still off — no half state where the app believes reminders are on and
  /// nothing can ever fire. A denial is kept (the intent is recorded) and
  /// explained: Android stops re-asking after the second refusal, and the way
  /// back is system settings, which the message names.
  static Future<void> _toggleMaster(
    BuildContext context,
    SettingsProvider settings,
    bool value,
  ) async {
    final rescheduler = context.read<NotificationRescheduler>();
    if (value) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (_) => const _PermissionRationaleDialog(),
      );
      if (proceed != true || !context.mounted) return;
      final granted = await rescheduler.requestPermission();
      if (!context.mounted) return;
      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Android is still blocking Elara\u2019s reminders. You can '
              'allow them in system settings whenever you like.',
            ),
          ),
        );
      }
    }
    await settings.setNotificationsEnabled(value);
    if (!context.mounted) return;
    await rescheduler.reschedule();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final type = context.type;
    final tokens = context.elara;
    Future<void> apply(Future<bool> Function(bool) setter, bool value) async {
      await setter(value);
      if (!context.mounted) return;

      await context.read<NotificationRescheduler>().reschedule();
    }

    return ElaraSubPage(
      title: 'Notifications',
      subtitle: 'Set up on this phone and delivered by the phone itself.',
      children: [
        ElaraRise(
          child: ProtoGroup(
            label: 'Reminders',
            children: [
              _ToggleRow(
                label: 'Enable notifications',
                subtitle: 'Master switch for all reminders.',
                value: settings.notificationsEnabled,
                onChanged: (value) => _toggleMaster(context, settings, value),
              ),
              _ToggleRow(
                label: 'Daily briefing',
                subtitle: 'A short morning summary of the current phase.',
                value: settings.notifyDailyBriefing,
                onChanged: (value) =>
                    apply(settings.setNotifyDailyBriefing, value),
                enabled: settings.notificationsEnabled,
              ),
              _ToggleRow(
                label: 'PMS warning',
                subtitle: 'Heads-up before the late luteal phase.',
                value: settings.notifyPmsWarning,
                onChanged: (value) => apply(settings.setNotifyPmsWarning, value),
                enabled: settings.notificationsEnabled,
              ),
              _ToggleRow(
                label: 'Ovulation window',
                subtitle: 'When the estimated fertile window opens.',
                value: settings.notifyOvulationWindow,
                onChanged: (value) =>
                    apply(settings.setNotifyOvulationWindow, value),
                enabled: settings.notificationsEnabled,
              ),
              _ToggleRow(
                label: 'Period start',
                subtitle: 'On the day a period is expected.',
                value: settings.notifyPeriodStart,
                onChanged: (value) => apply(settings.setNotifyPeriodStart, value),
                enabled: settings.notificationsEnabled,
              ),
              _ToggleRow(
                label: 'Climate spike',
                subtitle: 'When heat index or PM2.5 rises sharply.',
                value: settings.notifyClimateSpike,
                onChanged: (value) => apply(settings.setNotifyClimateSpike, value),
                enabled: settings.notificationsEnabled,
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.md),
        Text(
          'Turn prediction off and the phase, period and fertile-window '
          'reminders simply aren\u2019t scheduled \u2014 they don\u2019t sit queued.',
          style: type.caption(tokens.textSecondaryStrong),
        ),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });
  final String label;
  final String subtitle;
  final bool value;
  final Future<void> Function(bool value) onChanged;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final isOn = enabled && value;
    return ProtoCard(
      tone: ProtoCardTone.flat,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ElaraSpacing.md,
          vertical: ElaraSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: type.subtitle(
                      enabled ? tokens.textPrimary : tokens.textSecondaryStrong,
                      size: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              ),
            ),
            const SizedBox(width: ElaraSpacing.md),
            Switch.adaptive(
              value: isOn,
              onChanged: enabled ? (v) => onChanged(v) : null,
              activeTrackColor: tokens.accent,
              activeThumbColor: tokens.bgCard,
              inactiveTrackColor: tokens.track,
              inactiveThumbColor: tokens.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// The app's own sentence before Android's. The OS dialog asks "Allow Elara
/// to send you notifications?" with no reason attached; this says what they
/// are for and where they stay, in the voice the rest of the app speaks in.
class _PermissionRationaleDialog extends StatelessWidget {
  const _PermissionRationaleDialog();

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return AlertDialog(
      backgroundColor: tokens.bgCard,
      surfaceTintColor: tokens.transparent,
      title: Text(
        'Let Elara send reminders?',
        style: type.title(tokens.textPrimary, size: 18),
      ),
      content: Text(
        'Android asks before any app may show notifications. Elara uses '
        'them only for the reminders you turn on here — one phone, no '
        'accounts, nothing sent anywhere.',
        style: type.body(tokens.textSecondaryStrong),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Not now'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            'Continue',
            style: type.subtitle(tokens.textPrimary, size: 14),
          ),
        ),
      ],
    );
  }
}
