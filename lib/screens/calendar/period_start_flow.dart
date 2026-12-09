import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../widgets/date_sheet.dart';

Future<void> logPeriodStart(BuildContext context) async {
  final cycles = context.read<CycleProvider>();
  final prediction = context.read<PredictionProvider>();
  final today = dateOnly(DateTime.now());
  final picked = await showElaraDateSheet(
    context,
    initial: today,
    latest: today,
    earliest: DateTime(today.year - 2, today.month, 1),
    helpText: 'Which day did it start?',
  );
  if (picked == null || !context.mounted) return;
  final start = dateOnly(picked);
  final stored = await cycles.addCycle(startDate: start);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        stored == null
            ? (cycles.lastError ?? 'Could not log the period start.')
            : 'Logged ${formatShortDate(start)} as a period start.',
      ),
    ),
  );
  if (stored != null) {
    await prediction.refresh();
  }
}

const List<String> _monthNames = [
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
String formatShortDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1].substring(0, 3)} ${date.year}';
