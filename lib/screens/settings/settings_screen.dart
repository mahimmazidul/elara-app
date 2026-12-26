import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../data/medical_content.dart';
import '../../providers/consent_provider.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/voice.dart';
import '../../widgets/elara_screen.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../medical/medical_screen.dart';
import '../preferences/preferences_screen.dart';
import '../reminders/reminders_screen.dart';
import '../symptoms/symptoms_screen.dart';
import 'about_section.dart';
import 'appearance_page.dart';
import 'cycle_mode_section.dart';
import 'location_page.dart';
import 'notifications_page.dart';
import 'privacy_data_section.dart';
import '../../widgets/sub_page.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final consent = context.watch<ConsentProvider>();
    final preferences = context.watch<PreferencesProvider>();
    final symptoms = context.watch<SymptomsProvider>();
    final reminders = context.watch<RemindersProvider>();
    final cycles = context.watch<CycleProvider>();

    // The redesign's state lines: each row carries the line that says whether
    // it needs opening, so most of the time it does not.
    final herCount = preferences.herAnswers.length;
    final youCount = preferences.observations.length;
    final symDays = symptoms.markerDays().length;
    final planned = reminders.upcoming(days: 60).length;
    final themeText = switch (settings.themeMode) {
      ThemeMode.system => 'Follows the phone',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
    final versionText = AppInfo.version.split('+').first;

    return ElaraScreen(
      title: 'Settings',
      subtitle: 'Everything Elara does, in one place.',
      tabbed: true,
      children: [
        // The "Stays on this phone" summary card. Dismissible, and the
        // dismissal is stored, so it does not come back on the next launch -
        // it is an orientation the first time someone opens Settings, not a
        // status line that has to stay on the page.
        if (!settings.privacyCardDismissed) ...[
          ElaraRise(
            index: 0,
            child: _SummaryCard(
              icon: ElaraIcons.privacy,
              headline: 'Stays on this phone',
              body:
                  '${_plural(cycles.cycles.length, 'period start')} recorded '
                  'here, in the app\u2019s own storage. The only request Elara '
                  'makes is a weather forecast for your district.',
              onDismiss: () => settings.dismissPrivacyCard(),
            ),
          ),
          const SizedBox(height: ElaraSpacing.xxl),
        ],

        _Group(
          label: Voice.current.settingsGroupCycle,
          children: [
            ElaraListRow(
              title: 'Cycle mode',
              subtitle: settings.cycleMode.summary,
              icon: ElaraIcons.moon,
              onTap: () =>
                  Navigator.of(context).push(CycleModePage.route(context)),
            ),
            ElaraListRow(
              title: 'Preferences',
              subtitle:
                  '${Voice.current.statedCount(herCount)} \u00b7 '
                  '${Voice.current.noticedCount(youCount)}',
              icon: ElaraIcons.care,
              onTap: () =>
                  Navigator.of(context).push(PreferencesScreen.route(context)),
            ),
            ElaraListRow(
              title: 'Symptoms',
              subtitle: symDays == 0
                  ? 'Nothing recorded'
                  : 'Recorded on ${_plural(symDays, 'day')}',
              icon: ElaraIcons.symptom,
              onTap: () =>
                  Navigator.of(context).push(SymptomsScreen.route(context)),
            ),
            ElaraListRow(
              title: 'Care reminders',
              subtitle: planned == 0
                  ? 'Nothing planned'
                  : '${_plural(planned, 'plan')} coming up',
              icon: ElaraIcons.notification,
              onTap: () =>
                  Navigator.of(context).push(RemindersScreen.route(context)),
            ),
          ],
        ),

        const SizedBox(height: ElaraSpacing.xl),
        _Group(
          label: 'The app',
          children: [
            ElaraListRow(
              title: 'Notifications',
              subtitle: settings.notificationsEnabled
                  ? 'On \u00b7 ${settings.enabledReminderCount} of 5 reminders'
                  : 'Off',
              icon: ElaraIcons.notification,
              onTap: () =>
                  Navigator.of(context).push(NotificationsPage.route(context)),
            ),
            ElaraListRow(
              title: 'Location',
              subtitle: settings.locationSummary,
              icon: ElaraIcons.weather,
              onTap: () =>
                  Navigator.of(context).push(LocationPage.route(context)),
            ),
            ElaraListRow(
              title: 'Appearance',
              subtitle: themeText,
              icon: ElaraIcons.themeSystem,
              onTap: () =>
                  Navigator.of(context).push(AppearancePage.route(context)),
            ),
            ElaraListRow(
              title: 'Health information',
              subtitle:
                  '${medicalTopics.length} topics \u00b7 not personalised \u00b7 '
                  'sources dated',
              icon: ElaraIcons.medical,
              onTap: () =>
                  Navigator.of(context).push(MedicalScreen.route(context)),
            ),
          ],
        ),

        const SizedBox(height: ElaraSpacing.xl),
        _Group(
          label: 'Data',
          children: [
            ElaraListRow(
              title: 'Privacy and data',
              subtitle: consent.hasConsent
                  ? 'Consent recorded \u00b7 export, restore, delete'
                  : 'Consent not recorded',
              icon: ElaraIcons.privacy,
              onTap: () =>
                  Navigator.of(context).push(PrivacyPage.route(context)),
            ),
            ElaraListRow(
              title: 'About',
              subtitle:
                  'Elara $versionText \u00b7 open source \u00b7 ${AppInfo.license}',
              icon: ElaraIcons.info,
              onTap: () => Navigator.of(context).push(AboutPage.route(context)),
            ),
          ],
        ),
      ],
    );
  }

  static String _plural(int n, String noun) =>
      n == 1 ? '1 $noun' : '$n ${noun}s';
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.headline,
    required this.body,
    this.onDismiss,
  });
  final IconData icon;
  final String headline;
  final String body;

  /// Null when the card cannot be dismissed; set it to show the close button.
  final VoidCallback? onDismiss;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Container(
      padding: const EdgeInsets.all(ElaraSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.bgCard,
        borderRadius: BorderRadius.circular(ElaraRadii.card),
        border: Border.all(color: tokens.divider),
        boxShadow: ElaraShadows.card,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.phaseFill('follicular'),
              borderRadius: BorderRadius.circular(22),
              boxShadow: ElaraShadows.card,
            ),
            child: Icon(icon, size: 20, color: tokens.phaseText('follicular')),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  headline,
                  style: type.headline(tokens.textPrimary, size: 19),
                ),
                const SizedBox(height: ElaraSpacing.sm),
                Text(
                  body,
                  style: type.body(tokens.textSecondaryStrong, size: 14.5),
                ),
              ],
            ),
          ),
          if (onDismiss != null) ...[
            const SizedBox(width: ElaraSpacing.sm),
            // Aligned to the headline rather than centred on the card, so the
            // ✕ reads as belonging to the title. 44x44 of hit area around a
            // 18px glyph: the glyph is what she aims at, not the target size.
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                tooltip: 'Hide this',
                onPressed: onDismiss,
                icon: Icon(
                  ElaraIcons.close,
                  size: 18,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.label, required this.children});
  final String label;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: ElaraSpacing.xxs,
            bottom: ElaraSpacing.xs,
          ),
          child: Text(
            label.toUpperCase(),
            style: context.type
                .caption(tokens.textSecondaryStrong, size: 11)
                .copyWith(letterSpacing: 0.8, fontWeight: FontWeight.w600),
          ),
        ),
        ElaraGlassGroup(children: children),
      ],
    );
  }
}

class CycleModePage extends StatelessWidget {
  const CycleModePage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const CycleModePage());
  }

  @override
  Widget build(BuildContext context) {
    return const ElaraSubPage(
      title: 'Cycle mode',
      // The prototype says "What Elara is allowed to claim. Nothing here
      // diagnoses anything…". The repo forbids the word "diagnose" in
      // user-facing copy (test/content/claims_test.dart), so this keeps the
      // meaning — the setting is about a forecast, not a clinical judgement —
      // without making a medical claim.
      subtitle:
          'What Elara is allowed to claim. Nothing here is a medical '
          'judgement; it is a statement about the forecast, and yours to make.',
      children: [CycleModeSection()],
    );
  }
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const PrivacyPage());
  }

  @override
  Widget build(BuildContext context) {
    return const ElaraSubPage(
      title: 'Privacy and data',
      // The prototype's subtitle. "What's stored, what protects it, how to
      // remove it" described the page's sections; the reference says the one
      // thing the page is for.
      subtitle:
          'One cycle history, on one phone, in the app\u2019s own '
          'storage.',
      children: [PrivacyDataSection()],
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const AboutPage());
  }

  @override
  Widget build(BuildContext context) {
    return const ElaraSubPage(
      title: 'About',
      subtitle: 'Version, licences and the source this is built from.',
      children: [AboutSection()],
    );
  }
}
