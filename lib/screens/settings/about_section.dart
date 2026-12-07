import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../providers/settings_provider.dart';
import '../../providers/update_provider.dart';
import '../../services/update_service.dart';
import '../../theme/elara_motion.dart';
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          ElaraSpacing.xl, ElaraSpacing.lg, ElaraSpacing.xl, 0),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElaraRise(
          child: ProtoSectionHeader(
            title: AppInfo.name,
            subtitle: AppInfo.tagline,
          ),
        ),

        // -- Details -----------------------------------------------------------
        ElaraRise(
          child: ProtoGroup(
            label: 'About',
            footer: 'Elara\u2019s own ensemble, developed from OpenCiclo and '
                'Flowlytics.',
            children: [
              _DetailRow(
                label: 'Version',
                value: updates.buildNumber == null
                    ? updates.displayVersion
                    : '${updates.displayVersion} '
                        '(build ${updates.buildNumber})',
              ),
              _DetailRow(label: 'Licence', value: AppInfo.license),
              _DetailRow(label: 'Developer', value: 'Md. Mazidul Islam Mahim'),
              _DetailRow(label: 'Prediction engine', value: 'elara-core'),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- Links ------------------------------------------------------------
        ElaraRise(
          child: ProtoGroup(
            label: 'Find it',
            children: [
              _LinkRow(
                label: 'Source code',
                icon: ElaraIcons.github,
                url: AppInfo.repositoryUrl,
              ),
              _LinkRow(
                label: 'Releases',
                icon: ElaraIcons.download,
                url: UpdateService.releasesPageUrl,
              ),
              _LinkRow(
                label: 'Facebook',
                icon: ElaraIcons.facebook,
                url: AppInfo.facebookUrl,
              ),
              _LinkRow(
                label: 'Telegram',
                icon: ElaraIcons.telegram,
                url: AppInfo.telegramUrl,
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- Limitations ------------------------------------------------------
        ElaraRise(
          child: ProtoCard(
            tone: ProtoCardTone.flat,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      ElaraIcons.info,
                      size: 18,
                      color: tokens.textSecondaryStrong,
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                    Expanded(
                      child: Text(
                        'An estimate, and how far to trust it',
                        style: type.subtitle(tokens.textPrimary, size: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  'Elara reads the dates you log and estimates from them. '
                  'Every window it shows carries the margin it was worked out '
                  'with. For contraception, or anything that worries you, it '
                  'points you to a clinician where it matters.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.sm),
                Text(
                  'Everything it records stays on this phone.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // -- Updates ---------------------------------------------------------
        ElaraRise(
          child: ProtoGroup(
            label: 'Updates',
            footer: 'Off by default. When it\u2019s on, Elara makes one request '
                'each time it opens.',
            children: [
              ElaraPressable(
                onTap: () => _checkForUpdates(context, updates),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: tokens.divider.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        ElaraIcons.download,
                        size: 18,
                        color: tokens.textSecondaryStrong,
                      ),
                    ),
                    const SizedBox(width: ElaraSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Check for updates',
                            style: type.bodyStrong(
                              tokens.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            updates.summary,
                            style: type.caption(tokens.textSecondaryStrong),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      ElaraIcons.disclosure,
                      size: 18,
                      color: tokens.textSecondaryStrong,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () =>
                          settings.setUpdatesAutoCheck(!settings.updatesAutoCheck),
                      child: Text(
                        'Check on start-up',
                        style: type.bodyStrong(tokens.textPrimary, size: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: ElaraSpacing.md),
                  ProtoToggle(
                    checked: settings.updatesAutoCheck,
                    onChanged: settings.setUpdatesAutoCheck,
                    label: 'Check on start-up',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
      ),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: type.label(tokens.textSecondaryStrong)),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: type.bodyStrong(tokens.textPrimary, size: 13),
            ),
          ),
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
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: tokens.divider.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: tokens.textSecondaryStrong),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Expanded(
            child: Text(
              label,
              style: type.bodyStrong(tokens.textPrimary, size: 14),
            ),
          ),
          const SizedBox(width: ElaraSpacing.sm),
          Icon(ElaraIcons.disclosure, size: 16, color: tokens.accentText),
        ],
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
      _ => 'Checking\u2026',
    };
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          ElaraSpacing.xl,
          ElaraSpacing.lg,
          ElaraSpacing.xl,
          ElaraSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: type.displayHeading(tokens.textPrimary)),
            const SizedBox(height: ElaraSpacing.xs),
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
                        : '${apk.name} \u00b7 ${apk.sizeLabel}',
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
                child: ProtoButton(
                  icon: ElaraIcons.download,
                  onPressed: apk == null
                      ? null
                      : () => openLink(context, apk.downloadUrl),
                  full: true,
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
