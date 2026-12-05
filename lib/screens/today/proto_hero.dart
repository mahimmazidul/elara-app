import 'package:material_ui/material_ui.dart';
import '../../data/partner_phases.dart';
import '../../models/elara_result.dart';
import '../../theme/elara_theme.dart';
import '../../utils/history_quality.dart';
import '../../widgets/cycle_dial.dart';
import '../../widgets/primitives.dart';

class ProtoHero extends StatelessWidget {
  const ProtoHero({
    super.key,
    required this.result,
    required this.phaseKey,
    required this.phaseLabel,
    required this.historyNotes,
    this.onInfo,
  });

  final ElaraResult result;
  final String phaseKey;
  final String phaseLabel;
  final List<HistoryNote> historyNotes;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final fc = result;
    final note = historyNotes.isNotEmpty ? historyNotes.first.message : null;
    final pg = partnerPhaseFor(phaseKey);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(40),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              Colors.white.withValues(alpha: 0.26),
              tokens.heroFill(phaseKey),
            ),
            tokens.heroFill(phaseKey),
            Color.alphaBlend(
              Colors.black.withValues(alpha: 0.2),
              tokens.heroFill(phaseKey),
            ),
          ],
        ),
        boxShadow: ElaraShadows.lift,
      ),
      child: Stack(
        clipBehavior: Clip.antiAlias,
        children: [
          Positioned(
            right: -80,
            top: -110,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(280, 280),
                painter: _OrbitRings(
                  color: tokens.onHero.withValues(alpha: 0.1),
                ),
              ),
            ),
          ),
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CycleDial(result: fc, onHero: true, onExplainEstimate: onInfo),
                if (pg != null) ...[
                  const SizedBox(height: ElaraSpacing.md),
                  Center(
                    child: Text(
                      pg.aka,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.type
                          .display(
                            tokens.onHero.withValues(alpha: 0.9),
                            size: 17,
                          )
                          .copyWith(fontStyle: FontStyle.italic, height: 1.3),
                    ),
                  ),
                ],
                if (note != null) ...[
                  const SizedBox(height: ElaraSpacing.md),
                  Text(
                    note,
                    style: context.type.caption(
                      tokens.onHero.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitRings extends CustomPainter {
  const _OrbitRings({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final centre = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(centre, 95, paint);
    canvas.drawCircle(centre, 73, paint);
    canvas.drawCircle(
      Offset(size.width - 10, 20),
      4.5,
      Paint()..color = color.withValues(alpha: 1),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitRings old) => old.color != color;
}
