import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/prediction_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/sub_page.dart';
import '../../utils/phase_timeline.dart';
import '../settings/location_page.dart';
import 'climate_strip.dart';

class WeatherPage extends StatelessWidget {
  const WeatherPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const WeatherPage());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final result = context.watch<PredictionProvider>().result;
    final snapshot = result?.environment;
    final phaseKey = phaseKeyOfResult(result) ?? 'unknown';
    return ElaraSubPage(
      title: 'Weather and air',
      subtitle:
          'Read from the forecast for the coordinates in settings, and cached '
          'on this phone so the screen works offline.',
      children: [
        if (snapshot == null)
          ElaraRise(
            child: ProtoCard(
              tone: ProtoCardTone.flat,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    ElaraIcons.weather,
                    size: 18,
                    color: tokens.textSecondaryStrong,
                  ),
                  const SizedBox(width: ElaraSpacing.sm),
                  Expanded(
                    child: Text(
                      'No weather recorded for today. When Elara can\u2019t '
                      'reach a forecast, it falls back to a seasonal table '
                      'for the area and says so on the card.',
                      style: type.body(tokens.textSecondaryStrong),
                    ),
                  ),
                ],
              ),
            ),
          )
        else ...[
          ElaraRise(
            child: ProtoCard(
              tone: ProtoCardTone.raised,
              child: ClimateStrip(snapshot: snapshot, phaseKey: phaseKey),
            ),
          ),
          const SizedBox(height: ElaraSpacing.lg),
        ],

        ElaraRise(
          child: ProtoCard(
            tone: ProtoCardTone.flat,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      ElaraIcons.weather,
                      size: 18,
                      color: tokens.textSecondaryStrong,
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                    Expanded(
                      child: Text(
                        'Why the weather is here',
                        style: type.bodyStrong(tokens.textPrimary, size: 15),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  'Heat index combines temperature and humidity into what the '
                  'body actually feels. In Dhaka it sits well above the air '
                  'temperature for most of the year. On the days it climbs, the '
                  'suggestions on Today shift: rest and fluids instead of a '
                  'walk, and no assumption that a bad day is only hormonal.',
                  style: type.body(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.sm),
                Text(
                  'Air quality is shown for the same reason. On a high PM2.5 '
                  'day, the suggestions keep her indoors.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),
        ElaraRise(
          child: ProtoGroup(
            label: 'Location',
            children: [
              ElaraPressable(
                onTap: () =>
                    Navigator.of(context).push(LocationPage.route(context)),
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
                        ElaraIcons.weather,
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
                            'Location',
                            style: type.bodyStrong(
                              tokens.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Change the coordinates the forecast is read for',
                            style: type.caption(tokens.textSecondaryStrong),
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
            ],
          ),
        ),
      ],
    );
  }
}
