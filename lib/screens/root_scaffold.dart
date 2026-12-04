import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/update_provider.dart';
import '../theme/elara_theme.dart';
import '../theme/elara_motion.dart';
import '../widgets/icons.dart';
import '../widgets/primitives.dart';
import '../widgets/status_bar_scrim.dart';
import 'calendar/calendar_screen.dart';
import 'insights/insights_screen.dart';
import 'settings/settings_screen.dart';
import 'today/log_sheet.dart';
import 'today/today_screen.dart';

class RootScaffold extends StatefulWidget {
  const RootScaffold({super.key});

  static const double railBreakpoint = 720;
  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold>
    with TickerProviderStateMixin {
  int _index = 0;

  int _direction = 0;

  late final AnimationController _navController;

  late final AnimationController _slideController;

  final ValueNotifier<double> _drag = ValueNotifier<double>(0);

  double _dragRaw = 0;

  static const double _swipeFraction = 0.16;

  static const double _dragLimitFraction = 0.34;

  bool _startupCheckAttempted = false;
  @override
  void initState() {
    super.initState();
    _navController = AnimationController(
      vsync: this,
      duration: ElaraMotion.medium,
    );
    _slideController = AnimationController(
      vsync: this,
      duration: ElaraMotion.slow,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_startupCheckAttempted) return;
    _startupCheckAttempted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = context.read<SettingsProvider?>();
      if (settings?.updatesAutoCheck != true) return;

      if (settings?.updateCheckDue != true) return;
      context.read<UpdateProvider?>()?.check();
    });
  }

  double _resist(double raw, double width) {
    final atStart = _index == 0 && raw > 0;
    final atEnd = _index == _tabCount - 1 && raw < 0;
    final scaled = (atStart || atEnd) ? raw * 0.22 : raw;
    final limit = width * _dragLimitFraction;
    return scaled.clamp(-limit, limit);
  }

  static int get _tabCount => _destinations.length;
  void _onDragStart(DragStartDetails details) {
    _dragRaw = 0;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragRaw += details.delta.dx;

    if (ElaraMotion.reduceMotion(context)) return;
    _drag.value = _resist(_dragRaw, MediaQuery.sizeOf(context).width);
  }

  void _onDragEnd(DragEndDetails details) {
    final width = MediaQuery.sizeOf(context).width;
    final distance = _dragRaw;
    final velocity = details.velocity.pixelsPerSecond.dx;
    _dragRaw = 0;

    _drag.value = 0;
    final travelled = distance.abs() > width * _swipeFraction;

    final flicked = velocity.abs() > 320 && distance.abs() > 24;
    if (!travelled && !flicked) return;
    final forwards = distance < 0;
    final target = _index + (forwards ? 1 : -1);
    if (target < 0 || target >= _tabCount) return;
    _selectTab(target);
  }

  @override
  void dispose() {
    _drag.dispose();
    _navController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _selectTab(int value) {
    if (value == _index) return;
    setState(() {
      _direction = value > _index ? 1 : -1;
      _index = value;
    });
    if (ElaraMotion.reduceMotion(context)) {
      _navController.value = 1.0;
      _slideController.value = 1.0;
    } else {
      _navController
        ..reset()
        ..forward();
      _slideController
        ..reset()
        ..forward();
    }
  }

  static const List<Widget> _tabs = [
    TodayScreen(),
    CalendarScreen(),
    InsightsScreen(),
    SettingsScreen(),
  ];
  static const List<({IconData icon, IconData selected, String label})>
  _destinations = [
    (icon: Icons.today_outlined, selected: Icons.today, label: 'Today'),
    (
      icon: Icons.calendar_month_outlined,
      selected: Icons.calendar_month,
      label: 'Calendar',
    ),
    (
      icon: Icons.insights_outlined,
      selected: Icons.insights,
      label: 'Insights',
    ),
    (
      icon: Icons.settings_outlined,
      selected: Icons.settings,
      label: 'Settings',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final isWide =
        MediaQuery.sizeOf(context).width >= RootScaffold.railBreakpoint;
    final content = ElaraContentWidth(
      maxWidth: isWide ? 720 : double.infinity,
      child: _SwipeTabs(
        drag: _drag,
        onStart: _onDragStart,
        onUpdate: _onDragUpdate,
        onEnd: _onDragEnd,
        child: _ScreenSlide(
          controller: _slideController,
          direction: _direction,
          child: IndexedStack(index: _index, children: _tabs),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: tokens.bgPrimary,
      extendBody: true,

      body: Stack(
        fit: StackFit.expand,
        children: [
          isWide
              ? Row(
                  children: [
                    _Rail(
                      index: _index,
                      onSelected: _selectTab,
                      onLog: () => showLogSheet(context),
                    ),
                    Expanded(child: content),
                  ],
                )
              : content,
          const ElaraStatusBarScrim(),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : ElaraNavBar(
              selectedIndex: _index,
              onSelected: _selectTab,
              onLog: () => showLogSheet(context),
            ),
    );
  }
}

class _SwipeTabs extends StatelessWidget {
  const _SwipeTabs({
    required this.drag,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.child,
  });
  final ValueListenable<double> drag;
  final GestureDragStartCallback onStart;
  final GestureDragUpdateCallback onUpdate;
  final GestureDragEndCallback onEnd;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: onStart,
      onHorizontalDragUpdate: onUpdate,
      onHorizontalDragEnd: onEnd,
      child: ValueListenableBuilder<double>(
        valueListenable: drag,
        builder: (context, dx, inner) =>
            Transform.translate(offset: Offset(dx, 0), child: inner),
        child: child,
      ),
    );
  }
}

class _ScreenSlide extends StatelessWidget {
  const _ScreenSlide({
    required this.controller,
    required this.direction,
    required this.child,
  });
  final AnimationController controller;
  final int direction;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (ElaraMotion.reduceMotion(context)) return child;
    final offset = CurvedAnimation(
      parent: controller,
      curve: ElaraMotion.curve,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: Offset(direction * 0.3, 0),
        end: Offset.zero,
      ).animate(offset),
      child: child,
    );
  }
}

class ElaraNavBar extends StatelessWidget {
  const ElaraNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onLog,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  final VoidCallback onLog;

  static const double barHeight = 64;

  static const double addButtonSize = 60;
  static const double addButtonRise = 22;

  static const Key cardKey = Key('elara-nav-card');
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ElaraSpacing.sm,
        addButtonRise,
        ElaraSpacing.sm,
        bottomInset + ElaraSpacing.sm,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: cardKey,
            constraints: const BoxConstraints(minHeight: barHeight),
            decoration: BoxDecoration(
              color: tokens.bgCard,
              borderRadius: BorderRadius.circular(ElaraRadii.card + 10),
              border: Border.all(color: tokens.divider),
              boxShadow: Theme.of(context).brightness == Brightness.dark
                  ? ElaraShadows.glassDark
                  : ElaraShadows.glass,
            ),
            child: Row(
              children: [
                _slot(0),
                _slot(1),

                const SizedBox(width: addButtonSize),
                _slot(2),
                _slot(3),
              ],
            ),
          ),
          Positioned(
            top: -addButtonRise,
            left: 0,
            right: 0,
            child: Center(
              child: _CentreAction(tokens: tokens, onTap: onLog),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slot(int i) => Expanded(
    child: _NavSlot(
      i: i,
      isSelected: i == selectedIndex,
      onTap: () => onSelected(i),
    ),
  );
}

class _CentreAction extends StatelessWidget {
  const _CentreAction({
    required this.tokens,
    required this.onTap,
    this.size = ElaraNavBar.addButtonSize,
  });
  final ElaraTokens tokens;
  final VoidCallback onTap;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log',
      child: Tooltip(
        message: 'Log',
        child: Material(
          color: tokens.textPrimary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                ElaraIcons.plus,
                size: size * 0.46,
                color: tokens.bgCard,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.i,
    required this.isSelected,
    required this.onTap,
  });
  final int i;
  final bool isSelected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final label = _RootScaffoldState._destinations[i].label;

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,

        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _NavIcon(i: i, isSelected: isSelected, tokens: tokens),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.caption(
                    isSelected
                        ? tokens.textPrimary
                        : tokens.textSecondaryStrong,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavIcon extends StatefulWidget {
  const _NavIcon({
    required this.i,
    required this.isSelected,
    required this.tokens,
  });
  final int i;
  final bool isSelected;
  final ElaraTokens tokens;
  @override
  State<_NavIcon> createState() => _NavIconState();
}

class _NavIconState extends State<_NavIcon> {
  bool _down = false;
  void _set(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = ElaraMotion.reduceMotion(context);
    final selected = widget.isSelected;

    final colour = selected
        ? widget.tokens.textPrimary
        : widget.tokens.textSecondaryStrong;
    final iconData = selected
        ? _RootScaffoldState._destinations[widget.i].selected
        : _RootScaffoldState._destinations[widget.i].icon;
    return GestureDetector(
      onTapDown: reduced ? null : (_) => _set(true),
      onTapUp: reduced ? null : (_) => _set(false),
      onTapCancel: reduced ? null : () => _set(false),
      child: AnimatedScale(
        scale: reduced ? 1.0 : (_down || selected ? 0.94 : 1.0),
        duration: ElaraMotion.press,
        curve: ElaraMotion.curve,
        child: AnimatedContainer(
          duration: ElaraMotion.medium,
          curve: ElaraMotion.curve,
          width: 52,
          height: 30,
          decoration: BoxDecoration(
            color: selected
                ? widget.tokens.accent.withValues(alpha: 0.22)
                : widget.tokens.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(iconData, size: 22, color: colour),
        ),
      ),
    );
  }
}

class NavFillGeometry {
  const NavFillGeometry({required this.left, required this.width});
  final double left;
  final double width;

  static const double stretchFraction = 0.12;
  static NavFillGeometry resolve({
    required int index,
    required int previousIndex,
    required int tabCount,
    required double pageWidth,
    required double t,
  }) {
    final tabWidth = pageWidth / tabCount;
    final from = previousIndex * tabWidth;
    final to = index * tabWidth;

    final bell = math.sin(math.pi * t.clamp(0.0, 1.0));
    final stretch = tabWidth * stretchFraction * bell;
    final left = from + (to - from) * t;
    return NavFillGeometry(left: left - stretch / 2, width: tabWidth + stretch);
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.index,
    required this.onSelected,
    required this.onLog,
  });
  final int index;
  final ValueChanged<int> onSelected;
  final VoidCallback onLog;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(right: BorderSide(color: tokens.divider)),
      ),
      child: NavigationRail(
        selectedIndex: index,
        onDestinationSelected: onSelected,
        backgroundColor: tokens.bgCard,
        indicatorColor: tokens.transparent,
        labelType: NavigationRailLabelType.all,

        leading: Padding(
          padding: const EdgeInsets.only(
            top: ElaraSpacing.md,
            bottom: ElaraSpacing.lg,
          ),
          child: _CentreAction(tokens: tokens, onTap: onLog, size: 48),
        ),
        destinations: [
          for (var i = 0; i < _RootScaffoldState._destinations.length; i++)
            NavigationRailDestination(
              icon: Icon(
                _RootScaffoldState._destinations[i].icon,
                color: i == index
                    ? tokens.accentText
                    : tokens.textSecondaryStrong,
              ),
              selectedIcon: Icon(
                _RootScaffoldState._destinations[i].selected,
                color: tokens.accentText,
              ),
              label: Text(
                _RootScaffoldState._destinations[i].label,
                style: TextStyle(
                  fontFamily: 'Hind Siliguri',
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: i == index
                      ? tokens.textPrimary
                      : tokens.textSecondaryStrong,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
