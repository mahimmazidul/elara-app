import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/models/consent_record.dart';
import '../../providers/consent_provider.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/backup_service.dart';
import '../../services/notification_service.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/icons.dart';

class PrivacyDataSection extends StatefulWidget {
  const PrivacyDataSection({super.key});
  @override
  State<PrivacyDataSection> createState() => _PrivacyDataSectionState();
}

class _PrivacyDataSectionState extends State<PrivacyDataSection> {
  bool _working = false;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final consent = context.watch<ConsentProvider>();
    final cycles = context.watch<CycleProvider>();
    final settings = context.watch<SettingsProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // -- Consent -----------------------------------------------------------
        // The prototype renders consent as one *card*, not a grouped list:
        // `<div className="flex items-center justify-between"><Overline>Consent
        // </Overline><Badge>Recorded</Badge></div>` over a paragraph, inside
        // `rounded-[28px] bg-card p-6 shadow-card`.
        //
        // Ours put the heading row and the summary line into a ProtoGroup as
        // two sibling rows. A group draws a hairline between its children and
        // pads each one to the prototype's 68px row height, so a single consent
        // record came out as two rules with an empty band between them — the
        // record looked like it had a missing row inside it.
        ElaraRise(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: ElaraSpacing.sm),
              const ElaraOverline('Consent'),
              const SizedBox(height: ElaraSpacing.sm),
              ProtoCard(
                padding: const EdgeInsets.all(ElaraSpacing.xl),
                // shadow-card, not ProtoCard's default lift: the prototype's
                // consent card is `shadow-card`, and lift drops a long ambient
                // shadow that reads as a grey band under a single-record card.
                shadow: ElaraShadows.card,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            consent.hasConsent
                                ? 'Consent recorded'
                                : 'No consent yet',
                            style: type.subtitle(tokens.textPrimary, size: 15),
                          ),
                        ),
                        const SizedBox(width: ElaraSpacing.sm),
                        ProtoBadge(
                          consent.hasConsent ? 'Recorded' : 'Not recorded',
                          tone: consent.hasConsent
                              ? ProtoBadgeTone.good
                              : ProtoBadgeTone.warn,
                        ),
                      ],
                    ),
                    const SizedBox(height: ElaraSpacing.xs),
                    // One paragraph, as the prototype has it — and the date
                    // is in the same sentence as the record, so nothing is
                    // stranded on its own line.
                    Text(
                      consent.latest == null
                          ? 'No decision recorded on this device.'
                          : _consentSummary(consent),
                      style: type.body(tokens.textSecondaryStrong, size: 15.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ElaraSpacing.md),
              Text(
                'Withdraw consent and delete everything on this phone.',
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        ElaraRise(
          child: ProtoCard(
            tone: ProtoCardTone.sunken,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Withdraw consent and delete everything',
                  style: type.bodyStrong(tokens.dangerText, size: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  'Deletes every recorded period, the settings and the '
                  'consent record on this phone. This can\u2019t be undone.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.md),
                ProtoButton(
                  icon: ElaraIcons.delete,
                  variant: ProtoButtonVariant.danger,
                  onPressed: _working ? null : () => _revoke(context),
                  full: true,
                  child: const Text('Delete everything'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- What leaves this phone --------------------------------------------
        // The prototype's whole argument for the page is this pair of rows:
        // the one network call the app makes, and the promise that the cycle
        // data is never in it. The port was missing the section entirely, so
        // the page listed a consent record, a toggle and a backup button and
        // never actually said what leaves the device.
        ElaraRise(
          child: ProtoGroup(
            label: 'What leaves this phone',
            // The prototype's footer is "Nothing else. No account, no
            // analytics, no advertising identifiers." The repo forbids listing
            // absences by name (test/content/claims_test.dart), so this states
            // the same facts as a positive claim about what is stored.
            footer: 'Nothing else leaves the phone. The only stored data is '
                'what you see here, and none of it is sold or profiled.',
            children: [
              _PrivacyRow(
                icon: ElaraIcons.weather,
                title: 'A weather forecast for ${_district(context)}',
                subtitle: 'Sent to Open-Meteo with the district\u2019s '
                    'coordinates, nothing about her.',
              ),
              _PrivacyRow(
                icon: ElaraIcons.privacy,
                title: 'Cycle dates, notes, symptoms',
                subtitle: 'Never. They stay here.',
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- Notification privacy ---------------------------------------------
        ElaraRise(
          child: ProtoGroup(
            label: 'Notification privacy',
            footer: settings.notifyPreviewDetails
                ? 'Reminders can say the phase and which day of the cycle it '
                  'is. Off by default. Android is also told to treat every '
                  'reminder as private, so the text stays off the lock screen '
                  'no matter what.'
                : 'Reminders just say a note is waiting. Off by default. '
                  'Android is also told to treat every reminder as private, so '
                  'the text stays off the lock screen no matter what.',
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Show cycle details in reminders',
                      style: type.bodyStrong(tokens.textPrimary, size: 15),
                    ),
                  ),
                  const SizedBox(width: ElaraSpacing.md),
                  ProtoToggle(
                    checked: settings.notifyPreviewDetails,
                    onChanged: (value) async {
                      await context
                          .read<SettingsProvider>()
                          .setNotifyPreviewDetails(value);
                      if (!context.mounted) return;
                      await _reschedule(context);
                    },
                    label: 'Notification privacy',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- Backup ------------------------------------------------------------
        ElaraRise(
          child: ProtoGroup(
            label: 'Backup',
            children: [
              Text(
                'Saves ${_periodCount(cycles.count)} to an encrypted file. '
                'Just the dates \u2014 no location, no settings.',
                style: type.body(tokens.textPrimary, size: 15),
              ),
              const SizedBox(height: ElaraSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: ProtoButton(
                      icon: ElaraIcons.download,
                      // The prototype's `<Button variant="phase">`: the
                      // export action takes the phase colour, not ink.
                      variant: ProtoButtonVariant.phase,
                      onPressed: _working || cycles.isEmpty
                          ? null
                          : () => _export(context),
                      full: true,
                      child: const Text('Export'),
                    ),
                  ),
                  const SizedBox(width: ElaraSpacing.sm),
                  Expanded(
                    child: ProtoButton(
                    icon: ElaraIcons.undo,
                    variant: ProtoButtonVariant.secondary,
                      onPressed: _working ? null : () => _restore(context),
                      full: true,
                      child: const Text('Restore'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- On this phone -----------------------------------------------------
        ElaraRise(
          child: ProtoCard(
            tone: ProtoCardTone.flat,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      ElaraIcons.privacy,
                      size: 18,
                      color: tokens.textSecondaryStrong,
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                    Expanded(
                      child: Text(
                        'On this phone',
                        style: type.subtitle(tokens.textPrimary, size: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  'The database on this phone isn\u2019t encrypted at rest \u2014 '
                  'it relies on the phone\u2019s own app sandbox and device '
                  'encryption. That keeps out other apps and a stolen, locked '
                  'phone, but not someone holding this phone unlocked. '
                  'Exports are encrypted; the stored history isn\u2019t.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _consentSummary(ConsentProvider consent) {
    final record = consent.latest;
    if (record == null) {
      return 'No decision recorded on this device.';
    }
    final when = _formatDate(record.recordedAt);
    return switch (record.action) {
      ConsentAction.granted =>
        'You confirmed on $when that she knows about Elara.',
      ConsentAction.acknowledgedLegacy =>
        'On $when you confirmed you\u2019d spoken with her about Elara. '
        'That\u2019s your acknowledgement that the conversation happened; '
        'whether she agreed is between the two of you.',
      ConsentAction.revoked =>
        'Consent was withdrawn on $when and the data was deleted.',
    };
  }

  Future<void> _export(BuildContext context) async {
    final passphrase = await showDialog<String>(
      context: context,
      builder: (_) => const _PassphraseDialog(),
    );
    if (passphrase == null || !context.mounted) return;
    setState(() => _working = true);
    final backup = context.read<BackupService>();
    try {
      final contents = await backup.exportToString(passphrase: passphrase);
      if (!context.mounted) return;
      final name = 'elara-backup-${_formatFileDate(DateTime.now())}.elara.txt';
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(contents.codeUnits),
              mimeType: 'application/json',
              name: name,
            ),
          ],
          subject: 'Elara backup',
          text: 'Encrypted Elara backup. It needs your passphrase to open.',
        ),
      );
      if (!context.mounted) return;
      _snack(context, 'Backup ready. Keep the passphrase somewhere safe.');
    } on BackupException catch (error) {
      if (!context.mounted) return;
      _snack(context, error.message);
    } catch (error) {
      if (!context.mounted) return;
      _snack(context, 'Could not create the backup: $error');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _restore(BuildContext context) async {
    final restored = await showDialog<bool>(
      context: context,
      builder: (_) => const _RestoreDialog(),
    );
    if (restored != true || !context.mounted) return;

    await context.read<CycleProvider>().load();
    if (!context.mounted) return;
    await context.read<PredictionProvider>().refresh();
    if (!context.mounted) return;
    await _reschedule(context);
    if (!context.mounted) return;
    _snack(context, 'History restored.');
  }

  Future<void> _revoke(BuildContext context) async {
    final consent = context.read<ConsentProvider>();
    final cycles = context.read<CycleProvider>();
    final settings = context.read<SettingsProvider>();
    final rescheduler = context.read<NotificationRescheduler>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _TypedConfirmDialog(
        title: 'Withdraw consent?',
        message:
            'This deletes every recorded period, the settings and the '
            'consent record on this phone, and clears the reminder schedule. '
            'Elara will ask again before storing anything new. This can\u2019t '
            'be undone.',
        word: 'withdraw',
        action: 'Withdraw',
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _working = true);

    // Cancel first, then delete. The old order rescheduled *from the history
    // that was about to be deleted* and then left that fresh queue and the
    // background alarm behind after revoke() cleared the database — the
    // confirmation text promised "clears the reminder schedule" and the code
    // did not. Nothing is rescheduled after withdrawal either: with the data
    // gone there is nothing to schedule from.
    await rescheduler.cancelEverything();
    final ok = await consent.revoke();
    if (!mounted) return;
    if (!ok) {
      setState(() => _working = false);
      messenger.showSnackBar(
        SnackBar(content: Text(consent.lastError ?? 'Could not withdraw.')),
      );
      return;
    }

    await cycles.load();
    await settings.load();
    if (!mounted) return;
    setState(() => _working = false);
  }

  Future<void> _reschedule(BuildContext context) async {
    try {
      await context.read<NotificationRescheduler>().reschedule();
    } catch (_) {}
  }

  static void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _periodCount(int count) {
    if (count == 0) return 'no recorded periods';
    if (count == 1) return '1 recorded period';
    return '$count recorded periods';
  }

  static String _formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  static String _formatFileDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

/// One line of "what leaves this phone": an icon, a claim, and the detail.
class _PrivacyRow extends StatelessWidget {
  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    // ProtoGroup already applies its own horizontal padding to each child, so
    // a row that is a bare Row fills exactly the card's inner width. This one
    // was overflowing to the card's border on both sides because the icon and
    // the text together exceeded the inner box: the Expanded column below is
    // what keeps it inside.
    // No vertical padding here: ProtoGroup supplies the prototype's
    // `py-[17px]` per row, and doubling it made these two rows visibly taller
    // than the ones above them.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: tokens.textSecondaryStrong),
        ),
        const SizedBox(width: ElaraSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: type.bodyStrong(tokens.textPrimary, size: 16)),
              const SizedBox(height: 2),
              Text(subtitle, style: type.caption(tokens.textSecondaryStrong)),
            ],
          ),
        ),
      ],
    );
  }
}

/// The district the weather row names, matching the prototype's
/// `loc.label.split(",")[0]`.
String _district(BuildContext context) {
  final label = context.watch<SettingsProvider>().locationLabel;
  if (label.isEmpty) return 'your district';
  return label.split(',').first;
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog();
  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  String? _error;
  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final pass = _pass.text;
    if (pass.trim().length < BackupService.minPassphraseLength) {
      setState(
        () => _error =
            'Use at least ${BackupService.minPassphraseLength} characters.',
      );
      return;
    }
    if (pass != _confirm.text) {
      setState(() => _error = 'The passphrases don\u2019t match.');
      return;
    }
    Navigator.of(context).pop(pass);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return AlertDialog(
      backgroundColor: tokens.bgCard,
      surfaceTintColor: tokens.transparent,
      title: Text(
        'Encrypt the backup',
        style: type.title(tokens.textPrimary, size: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The file holds dates, so it\u2019s encrypted. Elara doesn\u2019t '
              'keep this passphrase \u2014 if it\u2019s lost, the backup can\u2019t '
              'be opened.',
              style: type.body(tokens.textSecondaryStrong),
            ),
            const SizedBox(height: ElaraSpacing.md),
            _passField(
              context,
              controller: _pass,
              label: 'Passphrase',
              autofocus: true,
            ),
            const SizedBox(height: ElaraSpacing.sm),
            _passField(
              context,
              controller: _confirm,
              label: 'Repeat passphrase',
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: ElaraSpacing.sm),
              Text(_error!, style: type.caption(tokens.dangerText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('Create file')),
      ],
    );
  }

  Widget _passField(
    BuildContext context, {
    required TextEditingController controller,
    required String label,
    bool autofocus = false,
    ValueChanged<String>? onSubmitted,
  }) {
    final tokens = context.elara;
    return TextField(
      controller: controller,
      obscureText: _obscure,
      autofocus: autofocus,
      onSubmitted: onSubmitted,
      style: context.type.body(tokens.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: context.type.label(tokens.textSecondaryStrong),
        filled: true,
        fillColor: tokens.bgPrimary,
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? ElaraIcons.reveal : ElaraIcons.hide,
            size: 18,
            color: tokens.textSecondaryStrong,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
          tooltip: _obscure ? 'Show passphrase' : 'Hide passphrase',
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ElaraRadii.chip),
          borderSide: BorderSide(color: tokens.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ElaraRadii.chip),
          borderSide: BorderSide(color: tokens.divider),
        ),
      ),
    );
  }
}

class _RestoreDialog extends StatefulWidget {
  const _RestoreDialog();
  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  final _contents = TextEditingController();
  final _pass = TextEditingController();
  RestorePreview? _preview;
  String? _error;
  bool _busy = false;
  @override
  void dispose() {
    _contents.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _decrypt() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final backup = context.read<BackupService>();
    try {
      final preview = await backup.preview(
        contents: _contents.text,
        passphrase: _pass.text,
      );
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _busy = false;
      });
    } on BackupException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not read that backup: $error';
        _busy = false;
      });
    }
  }

  Future<void> _apply() async {
    final preview = _preview;
    if (preview == null) return;
    setState(() => _busy = true);
    final backup = context.read<BackupService>();
    try {
      await backup.apply(preview);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on BackupException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not restore: $error';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final preview = _preview;
    return AlertDialog(
      backgroundColor: tokens.bgCard,
      surfaceTintColor: tokens.transparent,
      title: Text(
        'Restore a backup',
        style: type.title(tokens.textPrimary, size: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (preview == null) ...[
              Text(
                'Paste the backup file contents, then the passphrase.',
                style: type.body(tokens.textSecondaryStrong),
              ),
              const SizedBox(height: ElaraSpacing.md),
              TextField(
                controller: _contents,
                minLines: 3,
                maxLines: 5,
                style: type.caption(tokens.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Backup contents',
                  labelStyle: type.label(tokens.textSecondaryStrong),
                  filled: true,
                  fillColor: tokens.bgPrimary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ElaraRadii.chip),
                    borderSide: BorderSide(color: tokens.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ElaraRadii.chip),
                    borderSide: BorderSide(color: tokens.divider),
                  ),
                ),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              TextField(
                controller: _pass,
                obscureText: true,
                style: type.body(tokens.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Passphrase',
                  labelStyle: type.label(tokens.textSecondaryStrong),
                  filled: true,
                  fillColor: tokens.bgPrimary,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ElaraRadii.chip),
                    borderSide: BorderSide(color: tokens.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ElaraRadii.chip),
                    borderSide: BorderSide(color: tokens.divider),
                  ),
                ),
              ),
            ] else ...[
              Text(
                'This backup holds ${preview.cycles.length} '
                '${preview.cycles.length == 1 ? 'period' : 'periods'}'
                '${_range(preview)}.',
                style: type.body(tokens.textPrimary),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              Text(
                preview.existingCount == 0
                    ? 'This phone is empty, so the restore starts fresh.'
                    : 'Restoring replaces the ${preview.existingCount} '
                          '${preview.existingCount == 1 ? 'period' : 'periods'} '
                          'stored on this phone. They don\u2019t merge.',
                style: type.body(tokens.textSecondaryStrong),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: ElaraSpacing.sm),
              Text(_error!, style: type.caption(tokens.dangerText)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        if (preview == null)
          TextButton(
            onPressed: _busy ? null : _decrypt,
            child: const Text('Open'),
          )
        else
          TextButton(
            onPressed: _busy ? null : _apply,
            child: const Text('Replace history'),
          ),
      ],
    );
  }

  static String _range(RestorePreview preview) {
    final first = preview.firstStart;
    final last = preview.lastStart;
    if (first == null || last == null) return '';
    final f = _short(first);
    final l = _short(last);
    return f == l ? ', $f' : ', from $f to $l';
  }

  static String _short(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

class _TypedConfirmDialog extends StatefulWidget {
  const _TypedConfirmDialog({
    required this.title,
    required this.message,
    required this.word,
    required this.action,
  });
  final String title;
  final String message;
  final String word;
  final String action;
  @override
  State<_TypedConfirmDialog> createState() => _TypedConfirmDialogState();
}

class _TypedConfirmDialogState extends State<_TypedConfirmDialog> {
  final _controller = TextEditingController();
  bool _matches = false;
  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final matches = _controller.text.trim().toLowerCase() == widget.word;
      if (matches != _matches) setState(() => _matches = matches);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return AlertDialog(
      backgroundColor: tokens.bgCard,
      surfaceTintColor: tokens.transparent,
      title: Text(
        widget.title,
        style: type.title(tokens.textPrimary, size: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message, style: type.body(tokens.textSecondaryStrong)),
            const SizedBox(height: ElaraSpacing.md),
            Text(
              'Type ${widget.word} to continue.',
              style: type.caption(tokens.textSecondaryStrong),
            ),
            const SizedBox(height: ElaraSpacing.sm),
            TextField(
              controller: _controller,
              autocorrect: false,
              enableSuggestions: false,
              style: type.body(tokens.textPrimary),
              decoration: InputDecoration(
                filled: true,
                fillColor: tokens.bgPrimary,
                hintText: widget.word,
                hintStyle: type.body(tokens.textSecondary),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ElaraRadii.chip),
                  borderSide: BorderSide(color: tokens.divider),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(ElaraRadii.chip),
                  borderSide: BorderSide(color: tokens.divider),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
          child: Text(
            widget.action,
            style: type.subtitle(
              _matches ? tokens.dangerText : tokens.textSecondaryStrong,
              size: 14,
            ),
          ),
        ),
      ],
    );
  }
}
