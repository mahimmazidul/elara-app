import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/date_keys.dart';
import '../models/elara_result.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import '../utils/phase_timeline.dart';
import 'icons.dart';
import 'primitives.dart';

const List<String> _months = [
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

DateTime _addDays(DateTime d, int days) =>
    DateTime(d.year, d.month, d.day + days);

String _compact(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _rangeLabel(DateTime start, DateTime end) {
  if (start.month == end.month) {
    return start.day == end.day
        ? _compact(start)
        : '${_compact(start)}–${end.day}';
  }
  return '${_compact(start)}–${_compact(end)}';
}

class CycleDial extends StatefulWidget {
  const CycleDial({
    super.key,
    required this.result,
    this.onHero = false,
    this.onExplainEstimate,
  });

  final ElaraResult result;
  final bool onHero;
  final VoidCallback? onExplainEstimate;

  @override
  State<CycleDial> createState() => _CycleDialState();
}

class _CycleDialState extends State<CycleDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cursor;
  late Animation<double> _angle;
  final FocusNode _focus = FocusNode(debugLabel: 'cycle-dial');
  bool _dragging = false;
  late int _selectedDay;

  ElaraResult get _r => widget.result;

  int get _length => _r.cycleLength.clamp(2, 120);

  DateTime get _cycleStart =>
      _r.nextPeriodDate.subtract(Duration(days: _length));

  int get _today => (_r.phase?.cycleDay ?? 1).clamp(1, _length);

  int get _day => _selectedDay.clamp(1, _length);

  double _targetAngle(int day) => (day - 0.5) / _length * 2 * math.pi;

  @override
  void initState() {
    super.initState();
    _selectedDay = _today;
    _cursor = AnimationController(vsync: this, duration: ElaraMotion.slow);
    _angle = AlwaysStoppedAnimation(_targetAngle(_today));
  }

  @override
  void didUpdateWidget(CycleDial old) {
    super.didUpdateWidget(old);
    if (old.result != widget.result) {
      final target = _today;
      if (target != _selectedDay) _selectedDay = target;
      _angle = AlwaysStoppedAnimation(_targetAngle(target));
    }
  }

  void _select(int day) {
    final clamped = day.clamp(1, _length);
    if (clamped == _selectedDay) return;
    setState(() => _selectedDay = clamped);
    final target = _targetAngle(clamped);
    final from = _angle.value;
    if ((target - from).abs() < 1e-6) return;
    if (ElaraMotion.reduceMotion(context) || _dragging) {
      _cursor.stop();
      _angle = AlwaysStoppedAnimation(target);
      return;
    }
    var delta = (target - from) % (2 * math.pi);
    if (delta > math.pi) delta -= 2 * math.pi;
    _angle = Tween<double>(
      begin: from,
      end: from + delta,
    ).chain(CurveTween(curve: ElaraMotion.curve)).animate(_cursor);
    _cursor
      ..duration = ElaraMotion.slow
      ..forward(from: 0);
  }

  void _fromPointer(Offset local, Size size) {
    final c = size.center(Offset.zero);
    final v = local - c;
    if (v.distance < 4) return;
    final a =
        (math.atan2(v.dy, v.dx) + math.pi / 2 + 2 * math.pi) % (2 * math.pi);
    _select((a / (2 * math.pi) * _length).floor() + 1);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowUp) {
      _select(_day + 1);
    } else if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowDown) {
      _select(_day - 1);
    } else if (key == LogicalKeyboardKey.home) {
      _select(1);
    } else if (key == LogicalKeyboardKey.end) {
      _select(_length);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _cursor.dispose();
    _focus.dispose();
    super.dispose();
  }

  List<(int startDay, int endDay, String key)> get _segments {
    final timeline = PhaseTimeline(
      lastPeriodStart: _cycleStart,
      cycleLength: _length,
    );
    final segs = <(int, int, String)>[];
    var start = 1;
    var key = _keyFor(timeline, 1);
    for (var day = 2; day <= _length; day++) {
      final k = _keyFor(timeline, day);
      if (k != key) {
        segs.add((start, day - 1, key));
        start = day;
        key = k;
      }
    }
    segs.add((start, _length, key));
    return segs;
  }

  String _keyFor(PhaseTimeline timeline, int day) => phaseKeyOf(
    timeline.dayFor(_cycleStart.add(Duration(days: day - 1))).phase,
  );

  String _phaseKeyForDay(int day) => phaseKeyOf(
    PhaseTimeline(
      lastPeriodStart: _cycleStart,
      cycleLength: _length,
    ).dayFor(_cycleStart.add(Duration(days: day - 1))).phase,
  );

  Color _arcColor(String key) {
    final tokens = context.elara;
    switch (key) {
      case 'menstrual':
      case 'follicular':
      case 'ovulatory':
      case 'luteal':
        return tokens.phaseFill(key);
      default:
        return widget.onHero
            ? tokens.onHero.withValues(alpha: 0.3)
            : tokens.divider;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final onHero = widget.onHero;
    final ink = onHero ? tokens.onHero : tokens.textPrimary;
    final muted = onHero
        ? tokens.onHero.withValues(alpha: 0.7)
        : tokens.textSecondaryStrong;
    final day = _day;
    final isToday = day == _today;
    final segments = _segments;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ElaraOverline(
                    '${_compact(_cycleStart)} — ${_compact(_r.nextPeriodDate)}'
                        .toUpperCase(),
                    color: muted,
                  ),
                  const SizedBox(height: 5),
                  Text('Your cycle', style: type.displayHeading(ink, size: 24)),
                ],
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(
                color: onHero
                    ? tokens.onHero.withValues(alpha: 0.12)
                    : tokens.bgPrimary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: onHero
                      ? tokens.onHero.withValues(alpha: 0.25)
                      : tokens.divider,
                ),
              ),
              child: Text(
                'Day $day of $_length',
                style: type.body(muted, size: 11).copyWith(height: 1.2),
              ),
            ),
          ],
        ),
        const SizedBox(height: ElaraSpacing.md),
        Center(child: _dial(context, day, isToday, segments, onHero)),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Drag the ring to explore',
                style: type.body(muted, size: 11),
              ),
            ),
            _TodayButton(
              enabled: !isToday,
              onTap: () => _select(_today),
              onHero: onHero,
            ),
          ],
        ),
        const SizedBox(height: ElaraSpacing.md),
        _Forecast(
          onHero: onHero,
          onExplain: widget.onExplainEstimate,
          nextPeriodDate: _r.nextPeriodDate,
          windowDays: _r.windowDays,
        ),
      ],
    );
  }

  Widget _dial(
    BuildContext context,
    int day,
    bool isToday,
    List<(int startDay, int endDay, String key)> segments,
    bool onHero,
  ) {
    final tokens = context.elara;
    final base = onHero
        ? tokens.onHero.withValues(alpha: 0.28)
        : tokens.divider;
    final cursor = onHero ? tokens.onHero : tokens.accent;
    final muted = onHero
        ? tokens.onHero.withValues(alpha: 0.7)
        : tokens.textSecondaryStrong;
    final painted = segments
        .map((s) => (s.$1, s.$2, _arcColor(s.$3)))
        .toList(growable: false);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(230.0, constraints.maxWidth);
        return Semantics(
          slider: true,
          focusable: true,
          label: 'Explore cycle day',
          value: 'Cycle day $day of $_length',
          increasedValue: day < _length
              ? 'Cycle day ${day + 1} of $_length'
              : null,
          decreasedValue: day > 1 ? 'Cycle day ${day - 1} of $_length' : null,
          onIncrease: day < _length ? () => _select(day + 1) : null,
          onDecrease: day > 1 ? () => _select(day - 1) : null,
          child: Focus(
            focusNode: _focus,
            onKeyEvent: _onKey,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                _focus.requestFocus();
                _fromPointer(d.localPosition, Size.square(size));
              },
              onPanStart: (d) {
                _dragging = true;
                _focus.requestFocus();
                _fromPointer(d.localPosition, Size.square(size));
              },
              onPanUpdate: (d) =>
                  _fromPointer(d.localPosition, Size.square(size)),
              onPanEnd: (_) => _dragging = false,
              onPanCancel: () => _dragging = false,
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _cursor,
                        builder: (context, _) => CustomPaint(
                          painter: CycleDialPainter(
                            segments: painted,
                            cycleLength: _length,
                            todayDay: _today,
                            cursorAngle: _angle.value,
                            base: base,
                            tick: muted,
                            paper: onHero
                                ? tokens.heroFill(_phaseKeyForDay(_today))
                                : tokens.bgCard,
                            cursor: cursor,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: size * 34 / 230,
                        vertical: size * 34 / 230,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _Centre(
                          day: day,
                          isToday: isToday,
                          todayDay: _today,
                          length: _length,
                          daysUntil: _r.daysUntilNextPeriod,
                          nextPeriodDate: _r.nextPeriodDate,
                          cycleStart: _cycleStart,
                          phaseKey: _phaseKeyForDay(day),
                          onHero: onHero,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Centre extends StatelessWidget {
  const _Centre({
    required this.day,
    required this.isToday,
    required this.todayDay,
    required this.length,
    required this.daysUntil,
    required this.nextPeriodDate,
    required this.cycleStart,
    required this.phaseKey,
    required this.onHero,
  });

  final int day;
  final bool isToday;
  final int todayDay;
  final int length;
  final int daysUntil;
  final DateTime nextPeriodDate;
  final DateTime cycleStart;
  final String phaseKey;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final tokens = context.elara;
    final ink = onHero ? tokens.onHero : tokens.textPrimary;
    final muted = onHero
        ? tokens.onHero.withValues(alpha: 0.7)
        : tokens.textSecondaryStrong;
    final swatchFill = tokens.phaseFill(phaseKey);
    final swatchText = tokens.phaseText(phaseKey);

    final String label;
    final String numeral;
    final String unit;
    final String dateLine;
    if (isToday) {
      if (daysUntil > 0) {
        label = 'Period in about';
        numeral = '$daysUntil';
        unit = daysUntil == 1 ? 'day' : 'days';
      } else if (daysUntil == 0) {
        label = 'Period estimated';
        numeral = 'Today';
        unit = '';
      } else {
        label = 'Period estimate was';
        numeral = '${-daysUntil}';
        unit = -daysUntil == 1 ? 'day ago' : 'days ago';
      }
      dateLine = 'Estimated · ${_compact(nextPeriodDate)}';
    } else {
      label = 'Exploring cycle day';
      numeral = '$day';
      unit = 'of $length';
      dateLine = _compact(cycleStart.add(Duration(days: day - 1)));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: type.body(muted, size: 11),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(numeral, style: type.displayNumber(ink, size: 56)),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 7),
              Text(unit, style: type.body(muted, size: 15)),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          dateLine,
          style: type.body(muted, size: 11),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: swatchFill.withValues(alpha: onHero ? 0.2 : 0.14),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_phaseIcon(phaseKey), size: 12, color: swatchText),
              const SizedBox(width: 4),
              Text(
                '${_phaseLabel(phaseKey)} phase',
                style: type
                    .body(swatchText, size: 11)
                    .copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Cycle day $day${isToday ? ' · Today' : ''}',
          style: type.body(muted, size: 11),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

String _phaseLabel(String key) => switch (key) {
  'menstrual' => 'Menstrual',
  'follicular' => 'Follicular',
  'ovulatory' => 'Ovulatory',
  'luteal' => 'Luteal',
  _ => 'Cycle',
};

IconData _phaseIcon(String key) => switch (key) {
  'menstrual' => ElaraIcons.care,
  'follicular' => ElaraIcons.food,
  'ovulatory' => ElaraIcons.mood,
  'luteal' => ElaraIcons.moon,
  _ => ElaraIcons.calendar,
};

class _TodayButton extends StatelessWidget {
  const _TodayButton({
    required this.enabled,
    required this.onTap,
    required this.onHero,
  });

  final bool enabled;
  final VoidCallback onTap;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final color = enabled
        ? (onHero ? tokens.onHero : tokens.accentText)
        : (onHero
              ? tokens.onHero.withValues(alpha: 0.5)
              : tokens.textSecondaryStrong);
    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Back to today',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.only(left: 10, right: 6),
          constraints: const BoxConstraints(minHeight: 40),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Today', style: type.body(color, size: 11)),
              const SizedBox(width: 5),
              Icon(ElaraIcons.undo, size: 12, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _Forecast extends StatelessWidget {
  const _Forecast({
    required this.onHero,
    required this.onExplain,
    required this.nextPeriodDate,
    required this.windowDays,
  });

  final bool onHero;
  final VoidCallback? onExplain;
  final DateTime nextPeriodDate;
  final int windowDays;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final accent = onHero ? tokens.onHero : tokens.accent;
    final muted = onHero
        ? tokens.onHero.withValues(alpha: 0.7)
        : tokens.textSecondaryStrong;
    final ink = onHero ? tokens.onHero : tokens.textPrimary;
    final start = nextPeriodDate;
    final end = _addDays(start, windowDays);
    return Container(
      padding: const EdgeInsets.only(top: 9, bottom: 11),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: onHero
                ? tokens.onHero.withValues(alpha: 0.2)
                : tokens.divider,
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(ElaraIcons.calendar, size: 21, color: accent),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Next period estimate', style: type.body(muted, size: 11)),
                const SizedBox(height: 4),
                Text(
                  _rangeLabel(start, end),
                  style: type
                      .body(ink, size: 12)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (onExplain != null)
            IconButton(
              onPressed: onExplain,
              tooltip: 'About this estimate',
              icon: Icon(ElaraIcons.info, size: 17, color: accent),
            ),
        ],
      ),
    );
  }
}

class CycleDialPainter extends CustomPainter {
  CycleDialPainter({
    required this.segments,
    required this.cycleLength,
    required this.todayDay,
    required this.cursorAngle,
    required this.base,
    required this.tick,
    required this.paper,
    required this.cursor,
  });

  final List<(int, int, Color)> segments;
  final int cycleLength;
  final int todayDay;
  final double cursorAngle;
  final Color base;
  final Color tick;
  final Color paper;
  final Color cursor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 320;
    canvas.save();
    canvas.scale(s);
    const c = Offset(160, 160);
    const r = 126.0;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = base,
    );
    final rect = Rect.fromCircle(center: c, radius: r);
    for (final (from, to, color) in segments) {
      final a = (from - 1) / cycleLength * 2 * math.pi - math.pi / 2 + 0.025;
      final b = to / cycleLength * 2 * math.pi - math.pi / 2 - 0.025;
      canvas.drawArc(
        rect,
        a,
        math.max(0.001, b - a),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
    final tickPaint = Paint()
      ..strokeWidth = 1
      ..color = tick.withValues(alpha: 0.36);
    for (var i = 0; i < cycleLength; i++) {
      final a = (i + 0.5) / cycleLength * 2 * math.pi - math.pi / 2;
      final major = i % 7 == 0;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * 143, c + dir * (major ? 150 : 146), tickPaint);
    }
    final ta = (todayDay - 0.5) / cycleLength * 2 * math.pi - math.pi / 2;
    final td = Offset(math.cos(ta), math.sin(ta));
    canvas.drawLine(
      c + td * 142,
      c + td * 152,
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = cursor,
    );
    final inner = Paint()
      ..style = PaintingStyle.fill
      ..color = base;
    const dots = 136;
    for (var i = 0; i < dots; i++) {
      final a = i / dots * 2 * math.pi;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 109, 0.5, inner);
    }
    final ca = cursorAngle - math.pi / 2;
    final p = c + Offset(math.cos(ca), math.sin(ca)) * r;
    canvas.drawCircle(p, 9, Paint()..color = paper);
    canvas.drawCircle(
      p,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = cursor,
    );
    canvas.drawCircle(p, 3.5, Paint()..color = cursor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CycleDialPainter old) =>
      old.cursorAngle != cursorAngle ||
      old.cycleLength != cycleLength ||
      old.todayDay != todayDay ||
      old.base != base ||
      old.cursor != cursor ||
      old.paper != paper ||
      old.segments.length != segments.length ||
      !_sameSegments(old.segments);

  bool _sameSegments(List<(int, int, Color)> other) {
    for (var i = 0; i < segments.length; i++) {
      if (segments[i] != other[i]) return false;
    }
    return true;
  }
}
