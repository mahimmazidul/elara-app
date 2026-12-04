# Elara web prototype → native handoff

This is a React prototype of the Elara UI, rebuilt from `mahimmazidul/elara-app`
(Flutter). It is written so each layer maps to a native layer one-to-one.

```
src/domain/   pure TypeScript, no React, no DOM  → port to Dart / Swift / Kotlin as-is
src/content/  JSON converted from the Dart data tables (health topics, phase
              guides, sourced guidance, 64 districts) → ship as bundled assets
src/store/    one persisted store + navigation   → repositories + a navigator
src/ui/       primitives, motion, tokens         → the widget library
src/screens/  one file per screen                → one widget per screen
```

## What changed from the original, and why

| Problem | Change |
| --- | --- |
| Today was a feed: hero, countdown, advice, 4 cards, 3 rows, climate, moon | Today is three things: **one saturated hero** (phase, wheel, countdown), **one swipeable row** of care ideas, **three tiles** that open pages. Guidance, sources, moon, weather and notes are one tap away, not one scroll away. |
| Suggestions were a wall of text | Each idea is a card: solid = she said or reported it, dashed = an estimate. The same solid/dashed language is on the calendar. |
| Random spaces: a reserved empty calendar row, dead lower halves on Calendar and Insights | The grid height animates to its week count. The selected day opens a panel underneath. Insights draws its charts inline instead of hiding them behind three rows. |
| Centre "+" covered content | Bar is a floating object; every scroll view reserves room for it and fades under it. |
| Flat | Three elevation levels only (`card`, `lift`, `bar`), a dyed-paper grain on the single hero panel, display serif for numbers and titles. |

## Tokens (`src/index.css` → theme object)

Every colour, shadow and radius is a CSS variable with the same name you would
give a native theme field. No screen contains a colour literal.

| Web variable | Native field | Notes |
| --- | --- | --- |
| `--paper`, `--paper-2`, `--card`, `--card-hi` | `surface`, `surfaceSunken`, `card`, `cardRaised` | light + dark values |
| `--ink`, `--ink-2`, `--ink-3`, `--on-ink` | `text`, `textSecondary`, `textTertiary`, `onInk` | |
| `--rose/sage/honey/violet` | `phase.<name>.dye` | fills, dots, strokes |
| `--*-ink` | `phase.<name>.text` | text-safe on `card` |
| `--*-hero` | `phase.<name>.hero` | the one saturated panel |
| `--phase`, `--phase-ink`, `--phase-hero` | `currentPhase.*` | set once at the root from today's phase; the whole app re-themes |
| `--sh-card/lift/bar` | `elevation.card/lift/bar` | ring + contact + ambient |
| `--night`, `--moonlight` | `moon.night`, `moon.light` | the moon is always bright-on-dark |

Type: **Newsreader** (display: titles, numerals, quotes) + **Hind Siliguri**
(UI and body; also draws Bengali). Spacing runs on 4 / 8 / 12 / 16 / 24 / 32 / 44.
Page padding 24. Row height ≥ 68. Tap targets ≥ 44.

## Motion spec (`src/ui/motion.tsx`)

| Name | Value | Used for |
| --- | --- | --- |
| `EASE` | cubic-bezier(0.32, 0.72, 0, 1) | pushes, reveals, height changes |
| `SPRING` | stiffness 460, damping 38 | press, toggles, tab pill, chips |
| `SHEET` | stiffness 340, damping 38 | bottom sheets |
| Push | 500 ms EASE in, 380 ms out | page slides in; the page beneath shifts −26% and dims 16% *following the page above frame by frame* |
| Swipe back | left 20 px edge; pops past 33% width or a fast flick | the page tracks the finger |
| Sheet | drag the handle; closes past 120 px or 650 px/s | |
| Dial | ticks fade in at 16 ms each; today's dot travels from 12 o'clock on a soft spring | on open |
| Count-up | 1 s, ease-out | countdown, day number |
| Tab change | 420 ms fade + 10 px rise; scroll position kept per tab | |
| Calendar month | 340 ms slide ±36 px; grid height animates | |

All of it is skipped when the OS "reduce motion" setting is on.

## Component → native widget

| Web | Native |
| --- | --- |
| `Screen` (large title that collapses into a bar) | `SliverAppBar.large` / `UINavigationBar` large title / `LargeTopAppBar` |
| `Group` + `Row` | grouped `ListView` / `List` with `insetGrouped` |
| `Sheet` | `showModalBottomSheet` / `.sheet` with detents / `ModalBottomSheet` |
| `Toggle`, `Segmented`, `Chip`, `CheckCircle` | `Switch`, `SegmentedButton`, `FilterChip`, `Checkbox` (round) |
| `PhaseDial`, `MoonGlyph`, charts | `CustomPainter` / `Canvas` / SwiftUI `Canvas`; they are plain SVG with the geometry inline |
| `Shell` navigator | `Navigator 2.0` / `NavigationStack` / `NavHost` |
| `Icon name="heat"` | map each semantic name once to Material Symbols / SF Symbols |

## Domain notes

- `prediction.ts` is a stand-in with the same contract as `elara-core`'s
  `ElaraResult` (cycle length, window, phase, confidence, estimators). Swap the
  body; screens keep working. Window = `ceil(SD)` over *all* intervals, never < 2 days.
- `phaseForDay`: ovulation = cycle length − 14; ovulatory window = −5…+1 days
  around it. For 29 days / 5 bleeding days: 1–5, 6–9, 10–16, 17–29.
- `care.ts` ordering is the product's rule: *she said* > *she reported* > *you noticed* >
  weather > phase. Keep it.
- `moon.ts` ports the Meeus series; the Hijri date here is the tabular calendar
  (the Flutter app uses Umm al-Qura through a package; expect a ±1 day difference).
- `backup.ts` is PBKDF2-SHA256 (250k) → AES-GCM; dates only. Same envelope on both platforms.

## Web-only placeholders

- Notifications are stored as preferences; a browser cannot schedule them.
- Weather is a live Open-Meteo request (the app's only network call) with a labelled
  seasonal fallback.
- The built-in sample household re-anchors to today until the first real edit.
  Settings → About → *Prototype tools* jumps it between the four phases.
