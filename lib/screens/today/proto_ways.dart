import 'package:material_ui/material_ui.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import 'care_suggestions.dart';

/// The prototype's Ways to help: a horizontal, swipeable row of care
/// suggestions. Each card is one concrete thing to do today. Reported and
/// preference-backed suggestions sit on solid cards; the phase and weather
/// driven ones sit behind a dashed outline, so the eye can tell what's
/// grounded in what she said from what's an estimate. Swiping a card away
/// lifts it, and the row can bring it back - the undo path for a card that
/// was actually worth keeping.
class ProtoWays extends StatefulWidget {
  const ProtoWays({
    super.key,
    required this.suggestions,
    required this.phaseKey,
  });

  final List<CareSuggestion> suggestions;
  final String phaseKey;

  @override
  State<ProtoWays> createState() => _ProtoWaysState();
}

class _ProtoWaysState extends State<ProtoWays> {
  final List<CareSuggestion> _held = [];
  int _pendingDismiss = -1;

  @override
  void initState() {
    _held.addAll(widget.suggestions);
    super.initState();
  }

  @override
  void didUpdateWidget(oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the dismissed set; only re-add cards that genuinely changed.
    final byTitle = <String, CareSuggestion>{
      for (final s in widget.suggestions) s.title: s,
    };
    final kept = _held.where((s) => byTitle.containsKey(s.title)).toList();
    for (final s in byTitle.values) {
      if (!kept.any((k) => k.title == s.title)) kept.add(s);
    }
    _held
      ..clear()
      ..addAll(kept);
  }

  void _dismiss(CareSuggestion suggestion) {
    setState(() {
      _held.remove(suggestion);
      _pendingDismiss = suggestion.title.hashCode;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 4),
          content: const Text('Suggestion removed'),
          action: SnackBarAction(
            label: 'Undo',
            textColor: context.elara.accent,
            onPressed: () {
              setState(() {
                _held.insert(0, suggestion);
                _pendingDismiss = -1;
              });
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    if (_held.isEmpty) {
      return Text(
        'Nothing she has told you yet. Add something in Preferences, or '
        'record a symptom, and these become specific to her.',
        style: context.type.caption(tokens.textSecondaryStrong),
      );
    }
    return SizedBox(
      height: 188,
      child: ListView.separated(
        shrinkWrap: true,
        scrollDirection: Axis.horizontal,
        itemCount: _held.length,
        separatorBuilder: (_, _) => const SizedBox(width: ElaraSpacing.sm),
        itemBuilder: (context, index) {
          final suggestion = _held[index];
          return _SwipeableWay(
            suggestion: suggestion,
            phaseKey: widget.phaseKey,
            onDismiss: () => _dismiss(suggestion),
            isFading: _pendingDismiss == suggestion.title.hashCode,
          );
        },
      ),
    );
  }
}

class _SwipeableWay extends StatefulWidget {
  const _SwipeableWay({
    required this.suggestion,
    required this.phaseKey,
    required this.onDismiss,
    this.isFading = false,
  });

  final CareSuggestion suggestion;
  final String phaseKey;
  final VoidCallback onDismiss;
  final bool isFading;

  @override
  State<_SwipeableWay> createState() => _SwipeableWayState();
}

class _SwipeableWayState extends State<_SwipeableWay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _drag;

  double _x = 0;
  Offset _start = Offset.zero;

  @override
  void initState() {
    _controller = AnimationController(vsync: this, duration: ElaraMotion.fast);
    _drag = CurvedAnimation(parent: _controller, curve: ElaraMotion.ease);
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _settle(double x) {
    final width = MediaQuery.sizeOf(context).width;
    final threshold = -width * 0.42;
    if (x < threshold) {
      _controller.animateTo(
        -width,
        duration: ElaraMotion.medium,
        curve: ElaraMotion.ease,
      );
    } else if (x < -40) {
      _controller.animateTo(
        -width * 0.42,
        duration: ElaraMotion.fast,
        curve: ElaraMotion.ease,
      );
    } else {
      _controller.animateTo(
        0,
        duration: ElaraMotion.fast,
        curve: ElaraMotion.ease,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final known = widget.suggestion.basis.isKnown;
    final tint = tokens.phaseFill(widget.phaseKey);
    final card = _WayCard(
      suggestion: widget.suggestion,
      phaseKey: widget.phaseKey,
      known: known,
      tint: tint,
    );

    return SizedBox(
      width: 300,
      child: AnimatedBuilder(
        animation: _drag,
        builder: (context, child) {
          final progress =
              _drag.value /
              (MediaQuery.sizeOf(context).width.clamp(1.0, double.infinity));
          final dismissed = progress < -0.5;
          return IgnorePointer(
            ignoring: dismissed,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Opacity(
                      opacity: progress.clamp(0.0, 1.0),
                      child: Container(
                        width: 70,
                        height: 170,
                        decoration: BoxDecoration(
                          color: tokens.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(28),
                        ),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(_controller.value, 0),
                  child: Opacity(
                    opacity: (1 - progress.clamp(0.0, 1.0)).clamp(0.0, 1.0),
                    child: child,
                  ),
                ),
              ],
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: GestureDetector(
            onPanStart: (details) {
              _start = details.globalPosition;
              _controller.stop();
            },
            onPanUpdate: (details) {
              setState(() {
                _x = _start.dx - details.globalPosition.dx;
                _controller.value = _x.clamp(-400.0, 0.0);
              });
            },
            onPanEnd: (details) => _settle(_controller.value),
            onPanCancel: () => _settle(_controller.value),
            child: card,
          ),
        ),
      ),
    );
  }
}

class _WayCard extends StatelessWidget {
  const _WayCard({
    required this.suggestion,
    required this.phaseKey,
    required this.known,
    required this.tint,
  });

  final CareSuggestion suggestion;
  final String phaseKey;
  final bool known;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final tokens = context.elara;
    return ProtoCard(
      tone: known ? ProtoCardTone.raised : ProtoCardTone.dashed,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: known ? tint.withValues(alpha: 0.18) : null,
                  borderRadius: BorderRadius.circular(17),
                  border: known
                      ? null
                      : Border.all(color: tokens.divider, width: 1),
                ),
                child: Icon(
                  iconFor(suggestion.kind),
                  size: 17,
                  color: known
                      ? tokens.phaseText(phaseKey)
                      : tokens.textSecondaryStrong,
                ),
              ),
              if (suggestion.detail != null) ...[
                const SizedBox(width: ElaraSpacing.sm),
                Flexible(
                  child: Text(
                    suggestion.detail!,
                    style: type.caption(tokens.textSecondaryStrong, size: 11),
                  ),
                ),
              ],
              const Spacer(),
              Icon(
                known ? ElaraIcons.confirmed : ElaraIcons.observation,
                size: 15,
                color: known
                    ? tokens.phaseText(phaseKey)
                    : tokens.textSecondaryStrong,
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.xs),
          Text(
            suggestion.title,
            style: type.subtitle(tokens.textPrimary, size: 14.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            suggestion.body,
            style: type.caption(tokens.textSecondaryStrong, size: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: ElaraSpacing.xs),
          BasisLine(basis: suggestion.basis, phaseKey: phaseKey),
        ],
      ),
    );
  }
}
