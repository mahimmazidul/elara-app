import 'dart:async';

import 'package:flutter/widgets.dart';

/// Runs the shell's calendar-day check once a minute while the app is open.
///
/// The timer deliberately lives here, outside [PredictionProvider]: providers
/// must stay deterministic in widget tests, and the shell owns the lifetime of
/// this periodic work. Disposing the ticker cancels it.
class CalendarDayTicker extends StatefulWidget {
  const CalendarDayTicker({
    super.key,
    required this.onCalendarDayChanged,
    required this.child,
  });

  final VoidCallback onCalendarDayChanged;
  final Widget child;

  @override
  State<CalendarDayTicker> createState() => _CalendarDayTickerState();
}

class _CalendarDayTickerState extends State<CalendarDayTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) widget.onCalendarDayChanged();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
