import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/update_provider.dart';
import '../theme/elara_layout.dart';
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

  /// A side rail needs the height to hold a logo, the log button and four
  /// labelled destinations stacked. A phone in landscape is wide enough for the
  /// rail and far too short for it: at 873x393 the rail overflowed by 37dp,
  /// which is a striped bar through the page rather than a layout.
  ///
  /// Below this, the floating bar is used instead however wide the window is -
  /// it takes its height off the bottom, which a short window has to spare far
  /// more readily than it has 500dp of column to give away.
  static const double railMinHeight = 520;

  /// The one place the decision is made, so the scaffold and the page insets
  /// cannot disagree about whether there is a rail.
  static bool usesRail(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.width >= railBreakpoint && size.height >= railMinHeight;
  }

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  int _index = 0;

  late final PageController _pageController;

  bool _startupCheckAttempted = false;
  @override
  void initState() {
    super.initState();
    _pageController = PageController();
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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int value) {
    if (value == _index) return;
    setState(() => _index = value);
    // PageView's native page-snapping physics drive the transition; the
    // animate call is the tap-to-switch path. This keeps the slide on the
    // raster thread instead of an IndexedStack rebuild on the UI thread.
    if (!_pageController.hasClients) return;
    if (ElaraMotion.reduceMotion(context)) {
      _pageController.jumpToPage(value);
    } else {
      _pageController.animateToPage(
        value,
        duration: ElaraMotion.medium,
        curve: ElaraMotion.curve,
      );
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
    (icon: ElaraIcons.trend, selected: ElaraIcons.trend, label: 'Insights'),
    (
      icon: Icons.settings_outlined,
      selected: Icons.settings,
      label: 'Settings',
    ),
  ];
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final isWide = RootScaffold.usesRail(context);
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
      child: PageView.builder(
        controller: _pageController,
        itemCount: _tabCount,
        // The bar has to follow a content swipe. PageView moves itself
        // without telling anyone, so `_index` stayed on the old tab and the
        // bar kept highlighting Today while Calendar was on screen. A tap
        // path sets `_index` itself; this fires with the same value then,
        // which is a no-op.
        onPageChanged: (index) {
          if (index == _index) return;
          setState(() => _index = index);
        },
        itemBuilder: (context, index) => _KeptAlive(child: _tabs[index]),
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
                  // Baked into the colour's alpha rather than an `Opacity`
                  // wrapper: `Opacity` forces a saveLayer on every swipe
                  // frame, and this scrim covers the whole page.
                  child: Container(
                    color: const Color(0xFF000000).withValues(alpha: p * 0.16),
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
                    _BackGesture(
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                  ],
                ),
          const ElaraStatusBarScrim(),
          // The mirrored ramp at the bottom, for the floating bar. Above the
          // page in the same Stack - see [ElaraNavBarScrim] for why it cannot
          // live in the bottom bar's own slot.
          // The bottom ramp, behind the floating bar. Only on the phone
          // layout - the widget itself no-ops where a rail is used.
          //
          // Once, not twice: this was added a second time in a merge, and two
          // stacked copies of the same alpha gradient are not the gradient -
          // each layer re-multiplies the one under it, so the ramp went opaque
          // sooner than the stops say it should.
          //
          // `barTop` is worked out here rather than inside the scrim because
          // this context sits *above* the Scaffold: the inset it reads is the
          // real system inset, and it is the same arithmetic the bar uses
          // (inset + the air under the capsule + the capsule).
          if (!isWide)
            ElaraNavBarScrim(
              barTop: MediaQuery.paddingOf(context).bottom +
                  ElaraSpacing.md +
                  ElaraNavBar.heightFor(context),
            ),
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

  static int get _tabCount => _destinations.length;
}

/// Keeps a page's State alive while it is off-screen, so switching tabs does
/// not rebuild the whole screen. `PageView.builder` wraps each child in a
/// `KeepAlive` sliver (its `SliverChildBuilderDelegate` adds automatic
/// keep-alives), and this mixin opts the page in.
class _KeptAlive extends StatefulWidget {
  const _KeptAlive({required this.child});
  final Widget child;

  @override
  State<_KeptAlive> createState() => _KeptAliveState();
}

class _KeptAliveState extends State<_KeptAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    // The mixin's build is @mustCallSuper: it notifies the keep-alive
    // parent that this client is still in use.
    super.build(context);
    return widget.child;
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
            final flicked = d.velocity.pixelsPerSecond.dx > 550 && _dx > 40;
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
  //
  // On a short window - a phone in landscape, a split screen - 76 plus the
  // system inset is a fifth of the display, and the page behind it loses the
  // room to show a card. The bar drops to 60 there: the glyphs and labels are
  // the same size, the air around them is what goes.
  static const double barHeight = 76;
  static const double compactBarHeight = 60;

  /// Read the height for the window we are in. Every place that positions
  /// something against the bar - its own layout, the fade above it, and the
  /// clearance a page reserves - has to use this, not the constant, or the
  /// pieces come apart on the short window.
  static double heightFor(BuildContext context) =>
      ElaraLayout.of(context).isShort ? compactBarHeight : barHeight;

  /// The log button's diameter.
  ///
  /// It was `barHeight` - 76 - which put a button the full height of the
  /// capsule in the middle of it: the bar's one loud element rather than a
  /// button sitting in a bar. 56 is the smaller reading, and the `+` follows
  /// it (`size * 0.46` in `_CentreAction`), so the glyph shrinks with the
  /// circle instead of being left behind at the old weight.
  ///
  /// What the "same number as the bar" rule was really protecting still has to
  /// hold, and it does not need the two numbers to be equal:
  ///
  ///  * the button must not be taller than the bar, and
  ///  * its top edge must stay inside the fade's opaque stretch - the last
  ///    `addButtonRise` dp above the capsule - or the page shows through
  ///    behind it in the one place the bar is meant to be solid.
  ///
  /// The position below puts the button's centre `addButtonRise` above the
  /// bar's centre, so at 56 its top lands 8dp clear of the capsule: risen out
  /// of the bar, and still well inside the 18.
  static const double addButtonSize = 56;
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
    // One number for every part of this bar, read from the window. Before this
    // the constant was used in three places and the height actually painted was
    // a fourth number in between, so on a short window the fade would have
    // stopped in mid-air above the capsule.
    final barHeight = ElaraNavBar.heightFor(context);
    final isShort = ElaraLayout.of(context).isShort;
    // A short window gets the bar flush with the edges, not inset as a floating
    // capsule. In landscape the inset capsule was wide enough that the system's
    // own gesture strip and the phone's corner radius cut the last destination
    // off; edge to edge, the same destinations have the whole width.
    final side = isShort ? 0.0 : ElaraSpacing.md;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        0,
        side,
        bottomInset + (isShort ? 0 : ElaraSpacing.md),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // The fade above the bar: page colour growing out of the bar's top
          // edge and dissolving into the page a ramp above it.
          //
          // The direction matters more than anything else here, and it was the
          // wrong way round. The gradient ran opaque -> 0.8 -> transparent from
          // the *top* of the band to the bottom, so it drew a hard horizontal
          // edge across the card where it started and then got *clearer* as it
          // approached the bar. On the phone that read exactly as reported: a
          // line sliced through "Ask one specific question", the words below it
          // ghosted at falling opacity, and a dead strip of nothing between the
          // last line and the pill. Two red lines, one "blank space" - and it
          // was this band's own gradient doing all three.
          //
          // Correct: nothing at the top, solid at the bottom. Content fades out
          // as it goes under the bar, which is the only reading of "fading into
          // the navigation" that does not also erase the text above it.
          Positioned(
            left: 0,
            right: 0,
            bottom: barHeight,
            height: ElaraLayout.navFadeRamp + ElaraNavBar.addButtonRise,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tokens.bgPrimary.withValues(alpha: 0),
                      tokens.bgPrimary.withValues(alpha: 0.75),
                      tokens.bgPrimary,
                    ],
                    // The last stretch - the "+" rise and the bar's own top
                    // edge - is fully opaque, so nothing is half-legible
                    // through it.
                    stops: [
                      0,
                      ElaraLayout.navFadeRamp /
                          (ElaraLayout.navFadeRamp + ElaraNavBar.addButtonRise),
                      1,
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
              // `BackdropFilter` re-blurs everything painted beneath it on
              // every frame the page moves — on a phone, most of the cost of
              // scrolling Today. At 90% opacity the frosted blur is barely
              // perceptible, so the bar uses its translucent colour alone and
              // skips the per-frame backdrop pass entirely.
              child: Container(
                key: ElaraNavBar.cardKey,
                constraints: BoxConstraints(minHeight: barHeight),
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
          // The "+" rises above the bar and rotates 135° when the log is open.
          Positioned(
            top:
                -(isShort ? 10 : ElaraNavBar.addButtonRise) -
                (isShort ? 48 : ElaraNavBar.addButtonSize) / 2 +
                barHeight / 2,
            left: 0,
            right: 0,
            child: Center(
              child: _CentreAction(
                tokens: tokens,
                onTap: () => widget.onLog(),
                // 76dp on a landscape phone's 60dp bar is a fifth of the
                // display spent on one button. Smaller there, and the radius
                // that rounds its corners follows it.
                size: isShort ? 48 : ElaraNavBar.addButtonSize,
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
                  duration: ElaraMotion.duration(context, ElaraMotion.medium),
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
      child: Material(
        color: const Color(0x00000000),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),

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
      duration: ElaraMotion.duration(context, ElaraMotion.press),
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
