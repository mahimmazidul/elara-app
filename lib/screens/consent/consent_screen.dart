import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/consent_record.dart';
import '../../providers/consent_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/elara_theme.dart';
import '../../utils/voice.dart';
import '../../widgets/icons.dart';
import '../../widgets/moon_glyph.dart';
import '../../theme/elara_motion.dart';
import '../../widgets/primitives.dart';

class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key, required this.state});
  final ConsentState state;
  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _busy = false;
  String? _error;

  /// Drives the moon's phase as the invitation scrolls.
  ///
  /// The night panel scrolls with the page, so without this the moon is a
  /// fixed drawing of one night. The user asked for it to cycle as you scroll -
  /// full to new and round again - so the same 38% of the screen now carries a
  /// lunar month: down the page is forward in time.
  final _scroll = ScrollController();
  bool get _isUpgrade => widget.state == ConsentState.legacyAcknowledgementDue;
  bool get _isRevoked => widget.state == ConsentState.revoked;
  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final consent = context.read<ConsentProvider>();

    final ok = _isUpgrade
        ? await consent.acknowledgeLegacy(method: ConsentMethod.upgrade)
        : await consent.grant(method: ConsentMethod.setup);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = ok ? null : consent.lastError;
    });
  }

  Future<void> _deleteInstead() async {
    if (!_isUpgrade) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _ConfirmDeleteDialog(),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final consent = context.read<ConsentProvider>();
    final rescheduler = context.read<NotificationRescheduler>();
    // Cancel first, then delete. Rescheduling from the history about to be
    // removed would recreate the queue and background alarm that this action
    // explicitly promises to clear. The real service absorbs platform errors;
    // keep the same ordering for every NotificationRescheduler implementation.
    await rescheduler.cancelEverything();
    final ok = await consent.revoke();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = ok ? null : consent.lastError;
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    // The prototype's Onboarding is not a form and does not look like the
    // rest of the settings chrome: a full-bleed night-sky panel with the moon
    // in it, then a serif display headline on paper and a phase-coloured
    // button at the bottom. This screen was built from bare `Text` plus
    // `FilledButton`/`TextButton`, so it inherited Material's defaults —
    // sans headline, grey pill, black label — and read as an unstyled dialog
    // shipped by mistake.
    return Scaffold(
      backgroundColor: tokens.bgPrimary,
      // The night panel scrolls *with* the page rather than being pinned
      // above it. As a fixed header it ate 38% of the screen forever: on a
      // short phone the three promises and the button were pushed below the
      // fold and never came up, because only the lower half scrolled. One
      // scroll view, with the moon as its first child, moves the whole
      // invitation together.
      body: SafeArea(
        // The night runs to the very top edge, under the status bar, as it
        // does in the prototype.
        top: false,
        child: SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _Night(scroll: _scroll),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 28, 28, 28),
                // Arrives with the rest of the app's entrance motion rather
                // than appearing instantly.
                child: ElaraRise(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: ElaraSpacing.readableWidth,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The eyebrow keeps its own letter case. `ElaraOverline`
                        // upper-cases, which is right for a group label but
                        // wrong here: this line is prose ("Before you start"),
                        // and the content tests assert the sentence as written.
                        Text(
                          _isUpgrade ? 'One thing first' : 'Before you start',
                          style: type.label(tokens.textSecondaryStrong),
                        ),
                        const SizedBox(height: ElaraSpacing.sm),
                        Text(
                          _headline,
                          style: type.display(tokens.textPrimary, size: 34),
                        ),
                        const SizedBox(height: ElaraSpacing.md),
                        Text(
                          _intro,
                          style: type.body(tokens.textSecondaryStrong),
                        ),
                        const SizedBox(height: ElaraSpacing.md),
                        const _Point(
                          icon: ElaraIcons.privacy,
                          text:
                              'Cycle dates stay in this app, on this phone, in '
                              'storage only Elara can read.',
                        ),
                        const SizedBox(height: ElaraSpacing.sm),
                        _Point(
                          icon: Voice.current.isHerself
              ? ElaraIcons.hide
              : ElaraIcons.shared,
                          // Her own record: the bullet that would say someone
                          // else agreed instead says what leaves the phone.
                          text: Voice.current.isHerself
                              ? 'This record is yours to decide about alone. '
                                    'It lives in this app\u2019s own storage on '
                                    'this phone, and the one thing that leaves '
                                    'the phone is a district name, to look up '
                                    'the weather.'
                              : _isUpgrade
                              ? 'Someone else entered these dates, so Elara '
                                    'won\u2019t assume they were agreed to.'
                              : 'This is a shared decision. Elara works best '
                                    'when she knows it\u2019s there and '
                                    'you\u2019re happy for her to use it.',
                        ),
                        const SizedBox(height: ElaraSpacing.sm),
                        // The gate makes three promises and this is the third;
                        // the rebuild dropped it, and claims_test exists to
                        // notice exactly that.
                        const _Point(
                          icon: ElaraIcons.undo,
                          text:
                              'Take it back anytime from Settings. That also '
                              'deletes what\u2019s stored.',
                        ),
                        const SizedBox(height: ElaraSpacing.xl),
                        if (_error != null) ...[
                          Text(_error!, style: type.caption(tokens.dangerText)),
                          const SizedBox(height: ElaraSpacing.md),
                        ],
                        ProtoButton(
                          // The prototype's `<Button variant="phase">`: the
                          // one decisive action on the screen takes the phase
                          // colour, not Material's grey.
                          variant: ProtoButtonVariant.phase,
                          full: true,
                          onPressed: _busy ? null : _confirm,
                          child: _busy
                              ? SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.onPhase,
                                  ),
                                )
                              : Text(_primaryLabel),
                        ),
                        if (_isUpgrade) ...[
                          const SizedBox(height: ElaraSpacing.sm),
                          ProtoButton(
                            variant: ProtoButtonVariant.ghost,
                            full: true,
                            onPressed: _busy ? null : _deleteInstead,
                            child: const Text('Delete the records instead'),
                          ),
                        ],
                        const SizedBox(height: ElaraSpacing.md),
                        Text(
                          _footnote,
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The prototype's headline, not its eyebrow: "This is someone else's
  /// health information." is the sentence that carries the argument, and it
  /// was missing entirely in favour of a grey "Before you start" title.
  String get _headline {
    if (_isUpgrade) return 'Period dates are already on this phone.';
    // Not "Consent was withdrawn" — `_intro` already opens with that exact
    // sentence for this state, and the headline would say it twice. The
    // decision itself is the headline.
    if (_isRevoked) return 'Nothing is recorded until you decide again.';
    if (Voice.current.isHerself) return 'This is your health information.';
    return 'This is someone else\u2019s health information.';
  }

  String get _intro {
    // Hoisted above the voice split, because this sentence is true of the
    // reader's own decision in either release and names nobody else.
    if (_isRevoked) {
      return 'Consent was withdrawn and the stored data was deleted. Elara '
          'won\u2019t record anything until you decide again.';
    }
    if (Voice.current.isHerself) {
      // The upgrade state survives into her build: dates already on the phone
      // with no consent record behind them. It asks her to confirm the record is
      // hers, which is a different claim from "she agreed". The revoked line is
      // shared, because "consent was withdrawn" is true of her own decision and
      // names nobody else.
      if (_isUpgrade) {
        return 'Elara now asks whose record this is. Period dates are already '
            'on this phone, and they\u2019ve been kept. Nothing was assumed '
            'from them.';
      }
      return 'Elara keeps a menstrual cycle record for the person who has the '
          'cycle. That is your own health information, so it says what happens '
          'to it before it starts.';
    }
    if (_isUpgrade) {
      return 'Elara now asks who this data is about. Period dates are already '
          'recorded on this phone, and they\u2019ve been kept. Nothing was '
          'assumed from them.';
    }
    return 'Elara keeps a menstrual cycle record so a partner can care for '
        'her better. That\u2019s someone else\u2019s health information, so it '
        'asks before it starts.';
  }

  String get _primaryLabel {
    if (Voice.current.isHerself) {
      // Never "I agree" - nothing is being agreed to on anyone's behalf - and
      // never "She knows", because there is no her being spoken about.
      return _isUpgrade ? 'Yes, this is my record' : 'Start my record';
    }
    if (_isUpgrade) return 'We have talked about it';
    if (_isRevoked) return 'Start again';
    return 'She knows, and this is fine';
  }

  String get _footnote {
    if (Voice.current.isHerself) {
      // The partner build's footnote explains that her agreement cannot be
      // verified. Here there is nothing to verify: this says what is stored.
      return _isUpgrade
          ? 'This stores that the record is yours, and the date you said so, '
                'so the question is not asked again by accident.'
          : 'Elara stores your answer and the date it was given. Nothing is '
                'recorded before you choose, and nothing is sent if you '
                'change your mind.';
    }
    if (_isUpgrade) {
      return 'This records that you said you\u2019ve talked with her. Elara '
          'can\u2019t verify that, and doesn\u2019t treat it as her consent.';
    }
    return 'Elara can\u2019t check this. It stores your word and the date, so '
        'the question isn\u2019t asked again by accident.';
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: tokens.textSecondaryStrong),
        ),
        const SizedBox(width: ElaraSpacing.md),
        Expanded(
          child: Text(
            text,
            style: context.type.body(tokens.textSecondaryStrong),
          ),
        ),
      ],
    );
  }
}

class _ConfirmDeleteDialog extends StatelessWidget {
  const _ConfirmDeleteDialog();
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return AlertDialog(
      backgroundColor: tokens.bgCard,
      surfaceTintColor: tokens.transparent,
      title: Text(
        'Delete the recorded periods?',
        style: type.title(tokens.textPrimary, size: 18),
      ),
      content: Text(
        'The cycle dates stored on this phone will be deleted and the '
        'notification schedule cleared. This cannot be undone.',
        style: type.body(tokens.textSecondaryStrong),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Keep them'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            'Delete',
            style: type.subtitle(tokens.dangerText, size: 14),
          ),
        ),
      ],
    );
  }
}

/// The prototype's `Night`: a full-bleed night panel with a scattered star
/// field and the moon, filling the top ~38% of the screen. It is what makes
/// the first screen feel like an invitation rather than a gate, and the port
/// had dropped it entirely.
class _Night extends StatelessWidget {
  const _Night({required this.scroll});

  /// The page's scroll position. One full lunar month is spread across
  /// [_moonScrollSpan]; past that the moon keeps cycling rather than pinning at
  /// new, so a long page never ends up staring at a fixed phase.
  final ScrollController scroll;

  /// Pixels of scroll per lunar month. An animation period rather than a
  /// distance on purpose: "how far do I scroll to see the moon fill" should not
  /// change with the height of the display.
  static const double _moonScrollSpan = 520;

  /// The prototype's `STARS` list, as (x%, y%, radius) in a 100×100 viewBox.
  static const List<(double, double, double)> _stars = [
    (12, 18, 1.2),
    (28, 62, 0.9),
    (44, 12, 1.4),
    (70, 34, 1),
    (88, 14, 1.3),
    (94, 70, 0.9),
    (8, 80, 1),
    (58, 86, 1.1),
    (80, 90, 0.8),
    (20, 40, 0.8),
    (66, 8, 0.8),
    (36, 76, 0.7),
  ];

  @override
  Widget build(BuildContext context) {
    // The night is its own colour rather than a token: it is the one place in
    // the app that is dark in both themes, exactly as `--night` is in the
    // prototype.
    const night = Color(0xFF191623);
    const moonlight = Color(0xFFF6EFE6);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.38,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: night),
          CustomPaint(painter: _StarPainter(_stars, moonlight)),
          Center(
            // Rebuilt per scroll frame, but only this one glyph: the night,
            // the stars and the rest of the page are passed in as children and
            // are not rebuilt by the listener. RepaintBoundary isolates the
            // moon's repaint (it rotates every scroll frame) from the rest of
            // the page, so the scroll does not raster the whole consent screen.
            child: RepaintBoundary(
              child: AnimatedBuilder(
              animation: scroll,
              builder: (context, _) {
                // 0.0 is a full moon and 0.5 is new, matching
                // `MoonGlyph.phaseFraction`, so the last frame of one month
                // and the first of the next meet at the same phase with no
                // jump.
                final offset = scroll.hasClients ? scroll.offset : 0.0;
                final turn = (offset / _moonScrollSpan) % 1.0;
                // The glyph's own glow colour; the prototype's halo is
                // `drop-shadow-[0_0_30px_rgb(246_239_230/0.3)]`.
                return Transform.rotate(
                  // A whole turn across the month, so the lit edge travels the
                  // same direction the moon actually does - waxing on the
                  // right, waning on the left - rather than snapping from a
                  // full disc to a new one and back.
                  angle: turn * 2 * math.pi,
                  child: MoonGlyph(
                    phaseFraction: 0.2 + turn * 0.5,
                    size: 116,
                    lit: moonlight,
                    shadow: const Color(0x4DF6EFE6),
                  ),
                );
              },
            ),
          ),
          ),
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.stars, this.color);

  final List<(double, double, double)> stars;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (var i = 0; i < stars.length; i++) {
      final (x, y, r) = stars[i];
      paint.color = color.withValues(alpha: 0.35 + (i % 3) * 0.2);
      canvas.drawCircle(
        Offset(size.width * x / 100, size.height * y / 100),
        r * 0.45 * (size.width / 100),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) =>
      old.color != color || old.stars != stars;
}
