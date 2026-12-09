# Elara — Scroll Feel & Scroll-Linked Animation Plan

**Status:** Planned, not yet implemented. This document is the working spec
for the scroll/animation work. Another agent is working on the broader UI
redesign (see `cyclecare/redesign/IMPLEMENTATION_PLAN.md`); this plan covers
only scroll physics, scroll-linked motion, and scroll-path paint costs. It is
written to be non-conflicting with the redesign's fluid-motion contract.

**Scope:** the Elara app (`/home/user/elara-app`). The redesign's motion
contract defines press/chip/sheet/transition timings; this plan extends that
with **scroll-specific** physics and viewport-linked animation. Where the two
overlap, the redesign's shared motion presets in `lib/theme/elara_motion.dart`
are the single source of truth — this plan adds to that file, not around it.

## Problem

Two complaints from device use:

1. **Scrolling feels heavy.** The default `BouncingScrollPhysics` rubber-band
   is sluggish. The `ElaraMotion` file already defines tuned springs
   (`softSpring`, `spring`, `sheetSpring`) but they are used only for sheets
   and presses — **never for scrolling**.
2. **No animation to back up the scroll.** Content slides flat with no
   scroll-linked motion. The redesign's web prototype parallaxes the header,
   fades content as it leaves, and reveals cards as they enter. `ElaraRise`
   exists for staggered entrance but only fires once on mount, never on
   scroll.

## Where the jank comes from (verified)

| # | Source | Location | Why it costs |
|---|--------|----------|-------------|
| 1 | `ClipRRect` over a shadow-painting `DecoratedBox` | `lib/screens/today/proto_hero.dart` (~line 66) | Forces a `saveLayer` (offscreen buffer composite) on **every scroll frame** because the hero is inside the scrolling `CustomScrollView`. This is the single biggest jank source on the Today screen. |
| 2 | Default scroll physics | every `CustomScrollView`/`ListView` | `BouncingScrollPhysics` default spring is `mass 0.5, stiffness 100, ratio 1.1` — deliberately heavy. |
| 3 | No `RepaintBoundary` on scrolling content | Today screen hero, cards | The whole screen repaints on every scroll frame; no region is isolated. |

The calendar screen's `Opacity` at `calendar_screen.dart:619` is inside a
`TweenAnimationBuilder` — it is a selection-change animation, **not** a
per-scroll-frame cost. It is **not** in scope for this plan.

## Phase 1 — Scroll feel (removes the heaviness)

### 1. Add a tuned spring scroll physics to `ElaraMotion`

Create `ElaraScrollPhysics`, a `BouncingScrollPhysics` subclass that overrides
the `spring` getter to use a tuned `SpringDescription`. Target: snappier than
the default, lighter settle, slight overshoot at the end of a fling.

```dart
// In lib/theme/elara_motion.dart
class ElaraScrollPhysics extends BouncingScrollPhysics {
  const ElaraScrollPhysics({super.parent});

  @override
  SpringDescription get spring => const SpringDescription(
        mass: 0.5,
        stiffness: 280.0,   // 2.8× the default — snappier fling settle
        damping: 34.0,      // lightly damped: a touch of overshoot, not sluggish
      );
}
```

Rationale: stiffness 280 with damping 34 keeps a small overshoot (feels
alive) while settling roughly 2× faster than the default. Tuned to sit
between the default and the redesign's "responsive" intent without being
springy-bouncy.

### 2. Apply `ElaraScrollPhysics` to every scroll view

Add a shared getter and use it in all scroll containers:

- `lib/widgets/elara_screen.dart` — `CustomScrollView` (the shared screen wrapper)
- `lib/screens/today/today_screen.dart` — both `CustomScrollView`s
- `lib/screens/today/quiet_today.dart` — `CustomScrollView`
- `lib/screens/calendar/calendar_screen.dart` — `ListView`
- `lib/screens/medical/medical_screen.dart` — `SingleChildScrollView`
- `lib/screens/medical/medical_topic_screen.dart` — `SingleChildScrollView`

```dart
// In ElaraMotion:
static const ScrollPhysics scroll = ElaraScrollPhysics();
// usage: physics: ElaraMotion.scroll
```

### 3. Isolate the hero's per-frame saveLayer

Wrap the `ProtoHero`'s `ClipRRect` subtree in a `RepaintBoundary`:

```dart
// lib/screens/today/proto_hero.dart
child: RepaintBoundary(
  child: ClipRRect(
    borderRadius: radius,
    child: Stack(/* ... */),
  ),
)
```

This confines the `ClipRRect`'s offscreen composite to the hero region so it
does not force the entire scrolling screen to re-raster on every frame. The
hero still clips correctly; the rest of the page paints independently.

### 4. (Deferred) Calendar selection `Opacity`

`calendar_screen.dart:619` `Opacity` is a selection animation, not a scroll
cost. Deferred — replace with baked alpha only if profiling shows it matters.
**Not part of this pass.**

## Phase 2 — Scroll-linked animation (the "backing up")

All scroll-linked motion reads from the same `ScrollController` already owned
by each `CustomScrollView`. No new controllers. The motion presets come from
`ElaraMotion` so the redesign's shared-timing rule holds.

### 5. Scroll-linked parallax on the Today header

The `SliverAppBar` title (eyebrow + "Today") already collapses via
`CollapseMode.parallax`. Extend it: as the user scrolls, the eyebrow text
fades and translates up at a fraction of the scroll rate, matching the
prototype's `useTransform` pattern. Implement via the `flexibleSpace` reading
the scroll offset through the `FlexibleSpaceBar`'s built-in scroll metrics.

```dart
// In today_screen.dart SliverAppBar.flexibleSpace:
// The eyebrow's opacity = 1 - clamp((scrollOffset - 0) / 80, 0, 1)
// The eyebrow's translate Y = -scrollOffset * 0.5  (parallax factor)
```

The large "Today" title continues to collapse via the existing
`CollapseMode.parallax`; the eyebrow adds the extra parallax layer on top.

### 6. Scroll-aware card reveal (`ElaraRise` → viewport-triggered)

Today's cards use `ElaraRise(index: N)` which fires once on mount. Add a
`ScrollRise` variant that triggers its fade+lift when the card enters the
viewport, so sections animate in as the user scrolls down — not just on the
first paint.

```dart
// New widget in lib/widgets/motion.dart
class ScrollRise extends StatefulWidget {
  const ScrollRise({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 60),
    this.offset = 60.0,  // trigger when card is this many px into viewport
  });
  // ...
}
```

Implementation: a `NotificationListener<ScrollNotification>` watches scroll
position; when the card's top crosses `viewportBottom - offset`, it runs the
same fade+translate as `ElaraRise`. Once revealed, it does not re-animate.
Reduced-motion path returns the child immediately.

Use `ScrollRise` in place of `ElaraRise` for the Today screen sections
(hero, care suggestions, phase guidance) so the cascade happens on scroll.

### 7. Hero fade-out on scroll

`ProtoHero` fades as it scrolls out of view, so the transition from hero to
the content below is smooth rather than a hard cut:

```dart
// In today_screen.dart, wrap ProtoHero in a ScrollFade:
ScrollFade(
  fadeStart: 0,
  fadeEnd: 120,  // full fade across 120px of scroll
  child: ProtoHero(...),
)
```

`ScrollFade` reads the scroll offset and interpolates opacity. To avoid a
`saveLayer` on every scroll frame, bake the opacity into a wrapping
`ColoredBox` with `color: tokens.bgPrimary.withValues(alpha: 1 - t)` — a
plain paint-phase composite, not an offscreen buffer. (Same technique already
used for the compact bar in `elara_screen.dart`.)

## Phase 3 — Verification

1. `dart analyze lib/theme/elara_motion.dart lib/widgets/motion.dart
   lib/widgets/elara_screen.dart lib/screens/today/today_screen.dart
   lib/screens/today/proto_hero.dart lib/screens/today/quiet_today.dart
   lib/screens/calendar/calendar_screen.dart` — zero warnings (CI gate is
   `--fatal-infos`).
2. Widget tests for the Today screen and calendar to confirm no regressions
   in the date-picker flow or the hero layout.
3. Push; confirm CI green (Static analysis, Test shards 0-3, Screenshots,
   Android CI).

## Non-conflict notes for the redesign agent

- This plan **only** touches scroll physics, scroll-linked motion, and
  scroll-path paint isolation. It does **not** change the press/chip/sheet/
  transition timings defined in the redesign's fluid-motion contract.
- All new timings come from `lib/theme/elara_motion.dart` (the shared
  presets file) so there is one source of truth for motion durations and
  curves.
- The `ElaraRise` widget is kept; `ScrollRise` is a new sibling, not a
  replacement in the existing API. The redesign agent can use either.
- The hero `RepaintBoundary` is a paint-isolation change only — no visual
  change. It is safe to layer with any hero redesign.
- Scroll physics are applied at the scroll-view level, independent of which
  widgets live inside the scroll view. Redesigning screens inside the scroll
  does not conflict with swapping the physics.

## Files this plan touches

| File | Change |
|------|--------|
| `lib/theme/elara_motion.dart` | Add `ElaraScrollPhysics`, `scroll` static, `ScrollFade` helpers |
| `lib/widgets/motion.dart` | Add `ScrollRise`, `ScrollFade` widgets |
| `lib/widgets/elara_screen.dart` | Apply `ElaraMotion.scroll` physics |
| `lib/screens/today/today_screen.dart` | Apply physics, header parallax, `ScrollRise`, hero `ScrollFade` |
| `lib/screens/today/proto_hero.dart` | Wrap `ClipRRect` subtree in `RepaintBoundary` |
| `lib/screens/today/quiet_today.dart` | Apply physics |
| `lib/screens/calendar/calendar_screen.dart` | Apply physics to `ListView` |
| `lib/screens/medical/medical_screen.dart` | Apply physics |
| `lib/screens/medical/medical_topic_screen.dart` | Apply physics |
