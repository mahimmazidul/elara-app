import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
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
    // The prototype's `Icon` map, not Material's analogues: `today` is a Sun,
    // `calendar` is CalendarDays, `insights` is a TrendingUp arrow. Material's
    // filled/outlined pairs (today = a date card, insights = a chart axis)
    // are different drawings that only share a meaning.
    (icon: ElaraIcons.sun, selected: ElaraIcons.sun, label: 'Today'),
    (
      icon: ElaraIcons.calendarMonth,
      selected: ElaraIcons.calendarMonth,
      label: 'Calendar',
    ),
    (
      icon: ElaraIcons.trend,
      selected: ElaraIcons.trend,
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
    final width = MediaQuery.sizeOf(context).width;
    final progress = context.watch<ValueNotifier<double>>();

    // On the rail layout the cap is `double.infinity`, deliberately, and that
    // is what 720 used to be.
    //
    // `ElaraContentWidth` passes `constraints.copyWith(maxWidth: ...)` down. On
    // a phone-ish viewport the incoming maxWidth is the screen width, so a cap
    // of 720 binds and the content centres in 720 columns. Beside the rail the
    // incoming maxWidth is already the *remaining* width, and the screen is
    // wider — so the same 720 stopped shrinking the content and started
    // squeezing it. At 1024x768 the rail is 300 wide, leaving 724; capping at
    // 720 should have been harmless, but the Row had already given the rail its
    // width and the content column was then forced through layout again with a
    // tight 300px, which is why the hero rendered as a tall phone card and the
    // "20" broke across two lines. Infinite lets the column fill the space the
    // rail leaves, which is what a tablet layout wants anyway.
    final content = ElaraContentWidth(
      maxWidth: double.infinity,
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

    // The redesign's parallax: the root layer follows the page pushed above
    // it. As a page slides in (progress 0 -> 1) the root shifts left by
    // progress * W * 0.26 and dims by progress * 0.16.
    final parallax = AnimatedBuilder(
      animation: progress,
      builder: (context, child) {
        final p = progress.value;
        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.translate(
              offset: Offset(-p * width * 0.26, 0),
              child: child,
            ),
            if (p > 0.01)
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: p * 0.16,
                    child: Container(color: const Color(0xFF000000)),
                  ),
                ),
              ),
          ],
        );
      },
      child: content,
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
                    Expanded(child: parallax),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    parallax,
                    // The left edge is reserved for the back gesture.
                    _BackGesture(onBack: () => Navigator.of(context).maybePop()),
                  ],
                ),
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

/// The redesign's back gesture: the left edge is reserved for dragging the
/// current page back. A left-edge drag that crosses a threshold pops the
/// Navigator; otherwise it springs back.
class _BackGesture extends StatefulWidget {
  const _BackGesture({required this.onBack});
  final VoidCallback onBack;
  @override
  State<_BackGesture> createState() => _BackGestureState();
}

class _BackGestureState extends State<_BackGesture> {
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: 20,
      child: IgnorePointer(
        ignoring: _dx <= 0.01,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _dx = 0,
          onHorizontalDragUpdate: (d) {
            setState(() => _dx = d.delta.dx.clamp(0.0, width * 0.5));
          },
          onHorizontalDragEnd: (d) {
            final travelled = _dx > width * 0.33;
            final flicked =
                d.velocity.pixelsPerSecond.dx > 550 && _dx > 40;
            if (travelled || flicked) {
              widget.onBack();
            }
            setState(() => _dx = 0);
          },
          child: Transform.translate(
            offset: Offset(_dx, 0),
            child: Container(color: const Color(0x00000000)),
          ),
        ),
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

class ElaraNavBar extends StatefulWidget {
  const ElaraNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.onLog,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  final VoidCallback onLog;

  // The prototype's bar is `h-[76px]` *including* a 1px ring on each side.
  // Flutter's `Border.all` is painted inside the box, so an 76px bar with a
  // border was 76px of ink and read as a fatter capsule than the reference.
  static const double barHeight = 76;

  static const double addButtonSize = 66;
  static const double addButtonRise = 18;

  static const Key cardKey = Key('elara-nav-card');
  @override
  State<ElaraNavBar> createState() => _ElaraNavBarState();
}

class _ElaraNavBarState extends State<ElaraNavBar> {
  bool _logOpen = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        ElaraSpacing.md,
        0,
        ElaraSpacing.md,
        bottomInset + ElaraSpacing.md,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The redesign's gradient fade: paper fading to transparent above
          // the bar, so content scrolling under it settles.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: ElaraNavBar.barHeight + ElaraNavBar.addButtonRise,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tokens.bgPrimary,
                      tokens.bgPrimary.withValues(alpha: 0.8),
                      const Color(0x00000000),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The bar is `bg-card/90 backdrop-blur-xl` in the prototype: content
          // scrolling underneath is frosted, not read through. Painting 90%
          // card over the page left the labels of the scrolled card behind it
          // legible through the bar, which the reference never shows.
          //
          // The shadow is painted by this unclipped layer and the bar itself
          // sits inside the clip: a BackdropFilter blurs everything painted
          // into the bounds it is given, which includes a box's *shadow*, so
          // clipping the shadowing BoxDecoration blurred the bar's own shadow
          // into a grey halo.
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(38),
              boxShadow: ElaraShadows.bar,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              // The prototype's `bg-card/90` is nearly opaque: at 90% only a
              // tenth of what is behind the bar shows through. A
              // `BackdropFilter` is not free — it re-blurs everything painted
              // beneath it on every frame the page moves, which on a phone is
              // most of the cost of scrolling Today. A cheaper, still
              // convincing blur keeps the frosted edge without paying for a
              // full-screen backdrop pass under a 90%-opaque surface.
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: Container(
                  key: ElaraNavBar.cardKey,
                  constraints: const BoxConstraints(
                    minHeight: ElaraNavBar.barHeight,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgCard.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(38),
                  ),
                  child: Row(
                    children: [
                      _slot(0),
                      _slot(1),

                      const SizedBox(width: ElaraNavBar.addButtonSize),
                      _slot(2),
                      _slot(3),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // The "+" rises above the bar and rotates 135° when the log is open.
          Positioned(
            top: -ElaraNavBar.addButtonRise -
                ElaraNavBar.addButtonSize / 2 +
                ElaraNavBar.barHeight / 2,
            left: 0,
            right: 0,
            child: Center(
              child: _CentreAction(
                tokens: tokens,
                onTap: () => widget.onLog(),
                isOpen: _logOpen,
                onOpenChange: (v) => setState(() => _logOpen = v),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slot(int i) => Expanded(
    child: _NavSlot(
      i: i,
      isSelected: i == widget.selectedIndex,
      onTap: () => widget.onSelected(i),
    ),
  );
}

class _CentreAction extends StatelessWidget {
  const _CentreAction({
    required this.tokens,
    required this.onTap,
    this.size = ElaraNavBar.addButtonSize,
    this.isOpen = false,
    required this.onOpenChange,
  });
  final ElaraTokens tokens;
  final VoidCallback onTap;
  final double size;
  final bool isOpen;
  final ValueChanged<bool> onOpenChange;
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Log',
      child: Tooltip(
        message: 'Log',
        // The prototype's log button does two things at once on press: it
        // rotates 135 degrees to become a close button, and it scales to 0.9
        // while the finger is down. Only the rotation was ported, so the
        // button gave no confirmation that the tap had landed.
        child: ProtoPressScale(
          scale: ElaraMotion.pressIcon,
          child: Material(
          color: tokens.textPrimary,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              onOpenChange(!isOpen);
              onTap();
            },
            child: SizedBox(
              width: size,
              height: size,
              child: AnimatedRotation(
                turns: isOpen ? 0.375 : 0, // 135°
                duration: ElaraMotion.medium,
                curve: ElaraMotion.curve,
                child: Icon(
                  ElaraIcons.plus,
                  size: size * 0.46,
                  color: tokens.bgCard,
                ),
              ),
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
              // The selected tab gets the full accent-soft rounded-full pill
              // behind its icon (the redesign's layoutId="tab-pill").
              SizedBox(
                height: 32,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (isSelected)
                      Container(
                        width: 60,
                        height: 32,
                        decoration: BoxDecoration(
                          color: tokens.accentSoft,
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    _NavIcon(i: i, isSelected: isSelected, tokens: tokens),
                  ],
                ),
              ),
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
    // The prototype scales the *unselected* icons to 0.94 and leaves the
    // selected one at 1.0 (`animate={{ scale: on ? 1 : 0.94 }}`). Inverted,
    // the current tab was the shrunken one.
    return AnimatedScale(
      scale: reduced || selected ? 1.0 : 0.94,
      duration: ElaraMotion.press,
      curve: ElaraMotion.curve,
      child: Icon(iconData, size: 23, color: colour),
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
          child: _CentreAction(
            tokens: tokens,
            onTap: onLog,
            size: 48,
            isOpen: false,
            onOpenChange: (_) {},
          ),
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
