import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../providers/settings_provider.dart';
import '../../providers/update_provider.dart';
import '../../services/update_service.dart';
import '../../theme/elara_theme.dart';
import '../../utils/open_link.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';

class AboutSection extends StatelessWidget {
  const AboutSection({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final settings = context.watch<SettingsProvider>();
    final updates = context.watch<UpdateProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: ElaraSpacing.sm,
          runSpacing: ElaraSpacing.xxs,
          children: [
            Text(AppInfo.name, style: type.title(tokens.textPrimary, size: 18)),
            NumberText(
              updates.displayVersion,
              size: 13,
              color: tokens.textSecondaryStrong,
            ),
          ],
        ),
        const SizedBox(height: ElaraSpacing.xs),
        Text(AppInfo.tagline, style: type.body(tokens.textSecondaryStrong)),
        const SizedBox(height: ElaraSpacing.md),
        const Hairline(margin: 0),
        const SizedBox(height: ElaraSpacing.md),
        _AboutRow(
          label: 'Version',
          value: updates.buildNumber == null
              ? updates.displayVersion
              : '${updates.displayVersion} '
                    '(build ${updates.buildNumber})',
        ),
        const SizedBox(height: ElaraSpacing.sm),
        const _AboutRow(label: 'Licence', value: AppInfo.license),
        const SizedBox(height: ElaraSpacing.sm),
        const _AboutRow(label: 'Developer', value: 'Md. Mazidul Islam Mahim'),
        const SizedBox(height: ElaraSpacing.sm),
        const _AboutRow(label: 'Prediction engine', value: 'elara-core'),
        const SizedBox(height: ElaraSpacing.xs),
        Text(
          'Elara’s own ensemble, developed from OpenCiclo and Flowlytics.',
          style: type.caption(tokens.textSecondaryStrong, size: 12),
        ),
        const SizedBox(height: ElaraSpacing.md),

        _LinkRow(
          label: 'Source code',
          icon: ElaraIcons.github,
          url: AppInfo.repositoryUrl,
        ),
        const SizedBox(height: ElaraSpacing.sm),
        _LinkRow(
          label: 'Releases',
          icon: ElaraIcons.download,
          url: UpdateService.releasesPageUrl,
        ),
        const SizedBox(height: ElaraSpacing.md),

        const SizedBox(height: ElaraSpacing.sm),
        _LinkRow(
          label: 'Facebook',
          icon: ElaraIcons.facebook,
          url: AppInfo.facebookUrl,
        ),
        const SizedBox(height: ElaraSpacing.sm),
        _LinkRow(
          label: 'Telegram',
          icon: ElaraIcons.telegram,
          url: AppInfo.telegramUrl,
        ),
        const SizedBox(height: ElaraSpacing.md),

        const _LimitationsPanel(),
        const SizedBox(height: ElaraSpacing.md),

        _UpdateRow(
          status: updates.status,
          summary: updates.summary,
          isOffline: updates.isOffline,
          onCheck: () => _checkForUpdates(context, updates),
        ),
        const SizedBox(height: ElaraSpacing.md),
        _AutoCheckSwitch(
          value: settings.updatesAutoCheck,
          onChanged: (v) => settings.setUpdatesAutoCheck(v),
        ),
      ],
    );
  }

  Future<void> _checkForUpdates(
    BuildContext context,
    UpdateProvider updates,
  ) async {
    await updates.check();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.elara.bgCard,
      builder: (context) => _UpdateResultSheet(updates: updates),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: type.label(tokens.textSecondaryStrong)),
          const SizedBox(height: 2),
          Text(value, style: type.bodyStrong(tokens.textPrimary, size: 13)),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.icon, required this.url});
  final String label;
  final IconData icon;
  final String url;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraPressable(
      onTap: () => openLink(context, url),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
        child: Row(
          children: [
            Icon(icon, size: 20, color: tokens.textSecondaryStrong),
            const SizedBox(width: ElaraSpacing.md),
            Expanded(
              child: Text(
                label,
                style: type.body(tokens.textPrimary, size: 14),
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Icon(ElaraIcons.disclosure, size: 16, color: tokens.accentText),
          ],
        ),
      ),
    );
  }
}

class _LimitationsPanel extends StatelessWidget {
  const _LimitationsPanel();
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraGlass(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'An estimate, and how far to trust it',
            style: type.subtitle(tokens.textPrimary),
          ),
          const SizedBox(height: ElaraSpacing.xs),
          Text(
            'Elara reads the dates you log and estimates from them. Every '
            'window it shows carries the margin it was worked out with. For '
            'contraception, or anything that worries you, it points you to a '
            'clinician where it matters.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            'Everything it records stays on this phone.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
        ],
      ),
    );
  }
}

class _UpdateRow extends StatelessWidget {
  const _UpdateRow({
    required this.status,
    required this.summary,
    required this.isOffline,
    required this.onCheck,
  });
  final UpdateStatus status;
  final String summary;
  final bool isOffline;
  final VoidCallback onCheck;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraPressable(
      onTap: onCheck,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
        child: Row(
          children: [
            Icon(
              ElaraIcons.download,
              size: 20,
              color: tokens.textSecondaryStrong,
            ),
            const SizedBox(width: ElaraSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Check for updates',
                    style: type.label(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: type.bodyStrong(tokens.accentText, size: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Icon(ElaraIcons.disclosure, size: 16, color: tokens.accentText),
          ],
        ),
      ),
    );
  }
}

class _UpdateResultSheet extends StatelessWidget {
  const _UpdateResultSheet({required this.updates});
  final UpdateProvider updates;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final release = updates.release;
    final title = switch (updates.status) {
      UpdateStatus.available => 'Version ${release?.version} is available',
      UpdateStatus.current => 'Up to date',
      UpdateStatus.failed =>
        updates.isOffline ? 'Could not check for updates' : 'Check failed',
      _ => 'Checking…',
    };
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ElaraSpacing.lg,
          ElaraSpacing.sm,
          ElaraSpacing.lg,
          ElaraSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: type.subtitle(tokens.textPrimary)),
            const SizedBox(height: ElaraSpacing.sm),
            ..._body(context, tokens, type),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(
    BuildContext context,
    ElaraTokens tokens,
    ElaraTypography type,
  ) {
    final release = updates.release;
    final apk = release?.arm64Apk;
    switch (updates.status) {
      case UpdateStatus.available:
        return [
          if ((release?.notes ?? '').trim().isNotEmpty)
            Text(release!.notes.trim(), style: type.body(tokens.textPrimary)),
          if (apk != null) ...[
            const SizedBox(height: ElaraSpacing.md),
            Row(
              children: [
                Icon(
                  ElaraIcons.download,
                  size: 18,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
                Expanded(
                  child: Text(
                    apk.sizeLabel.isEmpty
                        ? apk.name
                        : '${apk.name} · ${apk.sizeLabel}',
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: ElaraSpacing.md),
          Text(
            'Elara won\u2019t install this for you. Android will ask you to '
            'confirm once the file\u2019s downloaded.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
          const SizedBox(height: ElaraSpacing.lg),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: apk == null
                      ? null
                      : () => openLink(context, apk.downloadUrl),
                  child: const Text('Download APK'),
                ),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Not now'),
              ),
            ],
          ),
        ];
      case UpdateStatus.current:
        return [
          Text(
            updates.message != null
                ? 'You\u2019re already on the latest release '
                  '(${updates.message}).'
                : 'You\u2019re already on the latest release.',
            style: type.body(tokens.textPrimary),
          ),
          const SizedBox(height: ElaraSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ),
        ];
      case UpdateStatus.failed:
        return [
          Text(
            updates.message ?? 'The update check did not produce an answer.',
            style: type.body(tokens.textPrimary),
          ),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            'Elara works offline \u2014 every screen still works without a '
            'connection, so nothing she\u2019s recorded changes.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
          const SizedBox(height: ElaraSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ),
        ];
      default:
        return const [];
    }
  }
}

class _AutoCheckSwitch extends StatelessWidget {
  const _AutoCheckSwitch({required this.value, required this.onChanged});
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: InkWell(
              onTap: () => onChanged(!value),
              borderRadius: BorderRadius.circular(ElaraRadii.chip),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Check on start-up',
                      style: type.subtitle(tokens.textPrimary, size: 14),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Off by default. When it\u2019s on, Elara makes one '
                      'request each time it opens.',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: tokens.accent,
            activeThumbColor: tokens.bgCard,
            inactiveTrackColor: tokens.track,
            inactiveThumbColor: tokens.textSecondary,
          ),
        ],
      ),
    );
  }
}
