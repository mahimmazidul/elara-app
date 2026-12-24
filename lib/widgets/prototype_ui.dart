import 'package:material_ui/material_ui.dart';
import 'date_sheet.dart';
import '../data/date_keys.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import '../utils/date_format.dart';
import 'icons.dart';
import 'motion.dart';

class ProtoSheet extends StatefulWidget {
  const ProtoSheet({
    super.key,
    required this.open,
    required this.onClose,
    required this.children,
    this.title,
    this.subtitle,
    this.footer,
  });

  final bool open;
  final VoidCallback onClose;
  final Widget children;
  final String? title;
  final String? subtitle;
  final Widget? footer;

  @override
  State<ProtoSheet> createState() => _ProtoSheetState();
}

class _ProtoSheetState extends State<ProtoSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  OverlayEntry? _entry;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: ElaraMotion.slow);
    if (widget.open) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _show();
      });
    }
  }

  @override
  void didUpdateWidget(covariant ProtoSheet old) {
    super.didUpdateWidget(old);
    if (widget.open && !_shown) {
      _show();
    } else if (!widget.open && _shown) {
      _hide();
    }
  }

  void _show() {
    final entry = OverlayEntry(
      builder: (_) => _SheetOverlay(
        controller: _controller,
        onClose: widget.onClose,
        title: widget.title,
        subtitle: widget.subtitle,
        footer: widget.footer,
        child: widget.children,
      ),
    );
    _entry = entry;
    Overlay.of(context).insert(entry);
    _shown = true;
    if (ElaraMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  void _hide() {
    if (ElaraMotion.reduceMotion(context)) {
      _controller.value = 0;
      _entry?.remove();
      _entry = null;
      _shown = false;
      return;
    }
    _controller.reverse().then((_) {
      if (!mounted) return;
      _entry?.remove();
      _entry = null;
      _shown = false;
    });
  }

  @override
  void dispose() {
    _entry?.remove();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _SheetOverlay extends StatefulWidget {
  const _SheetOverlay({
    required this.controller,
    required this.onClose,
    required this.child,
    this.title,
    this.subtitle,
    this.footer,
  });

  final AnimationController controller;
  final VoidCallback onClose;
  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? footer;

  @override
  State<_SheetOverlay> createState() => _SheetOverlayState();
}

class _SheetOverlayState extends State<_SheetOverlay> {
  double _drag = 0;
  double _screenH = 0;

  void _settle(double velocity) {
    final threshold = _screenH * 0.2;
    final shouldClose = _drag > threshold || (velocity > 600 && _drag > 20);
    if (shouldClose) {
      widget.controller.animateWith(
        ElaraMotion.sheetSpring(0, velocity: velocity),
      );
      Future<void>.delayed(const Duration(milliseconds: 320), () {
        if (mounted) widget.onClose();
      });
    } else {
      _drag = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    _screenH = MediaQuery.sizeOf(context).height;
    final t = widget.controller.value;
    final scrimOpacity = t.clamp(0.0, 1.0);
    final panelOffset = (1 - t) * _screenH + _drag;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            ignoring: t < 0.01,
            child: AnimatedOpacity(
              opacity: scrimOpacity,
              duration: ElaraMotion.duration(context, ElaraMotion.medium),
              child: Container(color: tokens.scrim),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Transform.translate(
            offset: Offset(0, panelOffset),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(34),
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.bgCard,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(34),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onVerticalDragUpdate: (d) {
                        setState(() => _drag = d.delta.dy.clamp(0.0, 200.0));
                      },
                      onVerticalDragEnd: (d) => _settle(d.primaryVelocity ?? 0),
                      onVerticalDragCancel: () => _settle(0),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 40,
                              height: 5,
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: tokens.divider.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            if (widget.title != null || widget.subtitle != null)
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (widget.title != null)
                                          Text(
                                            widget.title!,
                                            style: type.displayHeading(
                                              tokens.textPrimary,
                                            ),
                                          ),
                                        if (widget.subtitle != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            widget.subtitle!,
                                            style: type.caption(
                                              tokens.textSecondaryStrong,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: widget.onClose,
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: tokens.bgPrimary.withValues(
                                            alpha: 0.6,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          ElaraIcons.close,
                                          size: 18,
                                          color: tokens.textSecondaryStrong,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                        child: widget.child,
                      ),
                    ),
                    if (widget.footer != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                        child: widget.footer,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class ProtoAutoHeight extends StatelessWidget {
  const ProtoAutoHeight({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      child: AnimatedSize(
        duration: ElaraMotion.duration(context, ElaraMotion.medium),
        curve: ElaraMotion.ease,
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}

class ProtoChip extends StatelessWidget {
  const ProtoChip({
    super.key,
    this.selected = false,
    this.onTap,
    required this.label,
    this.icon,
  });

  final bool selected;
  final VoidCallback? onTap;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final surface = Container(
      height: 44,
      constraints: const BoxConstraints(minWidth: 44),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? tokens.textPrimary : tokens.bgCard,
        borderRadius: BorderRadius.circular(22),
        border: selected
            ? null
            : Border.all(color: tokens.divider.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 17,
              color: selected ? tokens.onHero : tokens.textSecondaryStrong,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              style: type.bodyStrong(
                selected ? tokens.onHero : tokens.textPrimary,
                size: 15,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return surface;
    return ElaraPressable(onTap: onTap, child: surface);
  }
}

class ProtoField extends StatelessWidget {
  const ProtoField({
    super.key,
    required this.label,
    this.hint,
    this.group = false,
    required this.children,
  });

  final String label;
  final String? hint;
  final bool group;
  final Widget children;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final inner = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            style: type.bodyStrong(tokens.textSecondaryStrong),
          ),
        ),
        const SizedBox(height: 8),
        children,
        if (hint != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(hint!, style: type.caption(tokens.textSecondaryStrong)),
          ),
        ],
      ],
    );
    return Semantics(label: label, child: inner);
  }
}

class ProtoSegmented<T extends String> extends StatelessWidget {
  const ProtoSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<({T value, String label, IconData? icon})> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final index = options.indexWhere((o) => o.value == value);
    return LayoutBuilder(
      builder: (context, constraints) {
        // The container's 4dp padding is outside the Stack, so the buttons
        // and the pill share the inner width, not the outer LayoutBuilder
        // width. Keep one segment for an empty control without dividing by
        // zero; an unmatched value simply has no selected pill.
        final optionCount = options.length == 0 ? 1 : options.length;
        final innerWidth = constraints.maxWidth > 8
            ? constraints.maxWidth - 8
            : 0.0;
        final pillW = innerWidth / optionCount;
        // Typed `double` explicitly: with a bare `0` on the untaken branch the
        // conditional's inferred type widens to `num`, which `EdgeInsets.only`
        // rejects and breaks every file that imports this widget.
        final double pillLeft = index < 0 ? 0.0 : index * pillW;
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: tokens.bgPrimary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                if (options.isNotEmpty && index >= 0)
                  Positioned(
                    left: 0,
                    top: 4,
                    bottom: 4,
                    child: AnimatedContainer(
                      duration: ElaraMotion.duration(
                        context,
                        ElaraMotion.medium,
                      ),
                      curve: ElaraMotion.ease,
                      width: pillW,
                      margin: EdgeInsets.only(left: pillLeft),
                      decoration: BoxDecoration(
                        color: tokens.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: ElaraShadows.card,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (var i = 0; i < options.length; i++)
                      Expanded(
                        child: _SegmentButton(
                          label: options[i].label,
                          icon: options[i].icon,
                          selected: i == index,
                          type: type,
                          tokens: tokens,
                          onTap: () => onChanged(options[i].value),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    this.icon,
    required this.selected,
    required this.type,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final ElaraTypography type;
  final ElaraTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 40,
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? tokens.textPrimary
                      : tokens.textSecondaryStrong,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: type.bodyStrong(
                  selected ? tokens.textPrimary : tokens.textSecondaryStrong,
                  size: 14.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProtoDatePicker extends StatelessWidget {
  const ProtoDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.direction,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String direction;

  List<({String label, int offset})> get _quick {
    if (direction == 'future') {
      return [
        (label: 'Today', offset: 0),
        (label: 'Tomorrow', offset: 1),
        (label: 'In 3 days', offset: 3),
      ];
    }
    return [
      (label: 'Today', offset: 0),
      (label: 'Yesterday', offset: -1),
      (label: '2 days ago', offset: -2),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final keys = _quick
        .map((q) => dateKey(DateTime.now().add(Duration(days: q.offset))))
        .toList();
    final custom = !keys.contains(value);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < _quick.length; i++)
          ProtoChip(
            selected: value == keys[i],
            onTap: () => onChanged(keys[i]),
            label: _quick[i].label,
          ),
        _PickButton(
          custom: custom,
          value: value,
          onTap: () async {
            // The app's own sheet, like every other picker. This was the last
            // `showDatePicker` in the tree.
            final now = dateOnly(DateTime.now());
            final picked = await showElaraDateSheet(
              context,
              initial: parseDateKey(value),
              latest: direction == 'future'
                  ? DateTime(now.year + 5, 12, 31)
                  : now,
              earliest: direction == 'past'
                  ? DateTime(now.year, now.month, 1)
                  : now,
            );
            if (picked != null && context.mounted) onChanged(dateKey(picked));
          },
        ),
      ],
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.custom,
    required this.value,
    required this.onTap,
  });
  final bool custom;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final label = custom ? formatShortDate(parseDateKey(value)) : 'Pick a date';
    return ElaraPressable(
      onTap: onTap,
      child: Container(
        height: 44,
        constraints: const BoxConstraints(minWidth: 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: custom ? tokens.textPrimary : tokens.bgCard,
          borderRadius: BorderRadius.circular(22),
          border: custom
              ? null
              : Border.all(color: tokens.divider.withValues(alpha: 0.5)),
        ),
        child: Text(
          label,
          style: type.bodyStrong(
            custom ? tokens.onHero : tokens.textPrimary,
            size: 15,
          ),
        ),
      ),
    );
  }
}
