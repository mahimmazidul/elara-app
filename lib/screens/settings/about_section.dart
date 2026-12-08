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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ElaraRise(child: _AppMarkBlock()),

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
              _DetailRow(
                label: 'Developer',
                value: 'Md. Mazidul Islam Mahim',
              ),
              _DetailRow(
                label: 'Prediction engine',
                value: 'elara-core',
              ),
              _DetailRow(
                label: 'Typefaces',
                value: 'Hind Siliguri \u00b7 Newsreader',
              ),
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

        // -- Medical limitation -----------------------------------------------
        ElaraRise(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xs),
            child: Text(
              'Elara is not a medical device and not a contraceptive. '
              'Predictions are calendar estimates built from the dates you '
              'log, and where contraception or a diagnosis is the question it '
              'points you to a clinician.',
              style: type.body(tokens.textSecondaryStrong, size: 14),
            ),
          ),
        ),
        const SizedBox(height: ElaraSpacing.xl),

        // -- The name ----------------------------------------------------------
        ElaraRise(
          child: ProtoCard(
            tone: ProtoCardTone.dashed,
            padding: const EdgeInsets.all(ElaraSpacing.xl),
            child: ProtoDisclosure(
              title: 'The name',
              child:
                  'Elara is a mortal woman in Greek myth, who carried her child '
                  'hidden beneath the earth. The classical material says '
                  'nothing about the moon or the body; a moon of Jupiter '
                  'carries her name. Here it is a modern, open reading of one '
                  'thing the two share: something carried quietly, for a long '
                  'time, by someone else. The moon in the interface is a motif '
                  'for that rhythm, not a claim about the myth.',
            ),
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
                // Two lines, not four. This had repeated the
                // medical-limitation paragraph directly above it almost
                // sentence for sentence. What stays is the claim that is not
                // made anywhere else on the page — where the data lives.
                Text(
                  'Elara reads the dates you log and estimates from them. '
                  'Every window carries the margin it was worked out with, '
                  'and everything it records stays on this phone.',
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
    // The prototype's Row: min-h-[68px], py-[17px], a 17px title and a 15px
    // value that sits on one line. The value used to be 13px inside a Flexible
    // at the default text scale, so "Hind Siliguri · Newsreader" wrapped onto
    // two lines and made the row taller than every other row on the page.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 17),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The prototype gives the title flex-1 and lets the value take
            // what it needs, shrinking only if it must. A fixed flex split
            // instead reserved 4/7 for the value, which wrapped "Hind Siliguri
            // · Newsreader" onto two lines when it fits on one.
            return Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: type.body(tokens.textPrimary, size: 17),
                  ),
                ),
                const SizedBox(width: ElaraSpacing.md),
                ConstrainedBox(
                  // 0.62 reserved so much that "Md. Mazidul Islam Mahim" and
                  // "Hind Siliguri · Newsreader" were pushed onto two lines
                  // each, which inflated five rows into near-card-height
                  // slabs on a phone. The label is short on every row, so the
                  // value can have the room it needs to stay on one line.
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.78,
                  ),
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    // Shrink rather than wrap to a second line: the prototype
                    // keeps one line per row, and a two-line value is what
                    // made this page feel padded out.
                    overflow: TextOverflow.ellipsis,
                    // Wraps rather than truncates when it genuinely does not
                    // fit: the prototype lets a long value take a second line.
                    // Ellipsising cut "Md. Mazidul Islam Mahim" mid-word, and
                    // the row exists to show that name.
                    style: type.body(tokens.textSecondaryStrong, size: 15),
                  ),
                ),
              ],
            );
          },
        ),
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
      child: ConstrainedBox(
        // Links are the lightest rows on the page; the 68px/17px row metric
        // that suits a titled detail row made four links fill a whole screen.
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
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
                  style: type.body(tokens.textPrimary, size: 17),
                ),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              Icon(ElaraIcons.disclosure, size: 18, color: tokens.textSecondaryStrong),
            ],
          ),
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

/// The prototype's About header: the app mark, the name in the display serif,
/// the version line, then the tagline — all centred. The Flutter page used to
/// start straight at the details card, so the most recognisable part of the
/// page was simply absent.
class _AppMarkBlock extends StatelessWidget {
  const _AppMarkBlock();

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Column(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: ElaraShadows.lift,
          ),
          child: const CustomPaint(
            size: Size(84, 84),
            painter: _AppMarkPainter(),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          AppInfo.name,
          style: type.display(tokens.textPrimary, size: 34),
        ),
        const SizedBox(height: ElaraSpacing.sm),
        Text(
          'Version ${AppInfo.version.split('+').first} \u00b7 Android',
          style: type.caption(tokens.textSecondaryStrong),
        ),
        const SizedBox(height: ElaraSpacing.md),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 250),
          child: Text(
            AppInfo.tagline,
            textAlign: TextAlign.center,
            style: type.body(tokens.textSecondaryStrong, size: 16.5),
          ),
        ),
      ],
    );
  }
}

/// The launcher mark, transcribed from the prototype's `Mark` SVG: a deep plum
/// squircle, a cream crescent cut from it, and one honey dot.
class _AppMarkPainter extends CustomPainter {
  const _AppMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 64.0;
    canvas.scale(scale);
    final rect = const Rect.fromLTWH(0, 0, 64, 64);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(16)),
      Paint()..color = const Color(0xFF38202F),
    );

    // M38 14a19 19 0 1 0 12 30A15 15 0 0 1 38 14z
    final crescent = Path()
      ..moveTo(38, 14)
      ..arcToPoint(
        const Offset(50, 44),
        radius: const Radius.circular(19),
        largeArc: true,
        clockwise: false,
      )
      ..arcToPoint(
        const Offset(38, 14),
        radius: const Radius.circular(15),
        clockwise: true,
      )
      ..close();
    canvas.drawPath(crescent, Paint()..color = const Color(0xFFFBF3E6));

    canvas.drawCircle(
      const Offset(47, 20),
      4.5,
      Paint()..color = const Color(0xFFD4956A),
    );
  }

  @override
  bool shouldRepaint(covariant _AppMarkPainter oldDelegate) => false;
}
