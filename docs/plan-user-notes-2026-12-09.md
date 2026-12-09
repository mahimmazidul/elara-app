# What you asked for — my understanding, before any code changes

Status: **understanding only. Nothing changed yet.** Twelve screenshots (14:09–14:26)
plus your answers. Where I have a question it is marked ❓.

---

## Part 1 — the twelve defects

| # | Your words | Cause I found | Fix |
|---|---|---|---|
| 1 | "Remove button don't work" | see below — very likely identified | fix in `cycle_provider` + `day_detail_sheet` |
| 2 | Symptom sheet: "darkmode theme, but why this is like this?" | white surface hardcoded, text themed | sheet follows theme |
| 3 | "How sure is this?" white in dark | same | sheet follows theme + restructure (Part 3) |
| 4 | Ways sheet white in dark | same | sheet follows theme |
| 5 | "This guide should be on the main page" | only reachable inside the Ways sheet | Part 3 |
| 6 | Settings: duplicate title, "doesn't look like an app" | page title **and** collapsed bar both draw "Settings" | remove duplicate, see Part 3 for ✕ |
| 7 | Care reminder sheet ruined in dark | white surface hardcoded | sheet follows theme |
| 8 | "What am I gonna do with these spaces?" + name cut off | label and value pinned to opposite edges; value ellipsized | natural-width rows, value wraps |
| 9 | "What's the point of this update checker then?" | GitHub 60/hr unauthenticated limit, shared by IP | cache + conditional requests (Part 4) |
| 10 | "A line ruining the UI" | collapsed bar draws a bottom border | drop the line |
| 11 | "Notification bar also not transparent" | the bar itself paints 94% of the page colour | Part 3 |
| 12 | "Only today stays on bar, not date" | collapsed bar shows title only | title **and** date, or neither |

### The dark-mode sheets (2, 3, 4, 7) are one bug

Five sheets paint their background as a hardcoded `Color(0xFFFFFEFB)` while their
text uses theme colours. In dark mode that gives a white sheet with pale text —
exactly your screenshots. The redesign's `Sheet` uses `bg-card`, which *is*
themed (`#171518` in dark). **The redesign wants a dark sheet here.** No judgement
call needed: the sheets should follow the theme.

Affected: `symptom_editor`, `care_reminder_editor`, `log_sheet`, `proto_ways`,
`today_screen`. `ElaraDateSheet` already does it correctly.

### The Remove button (1) — my leading theory

You said: *"dialog closes, period stays"*. That signature points at one line:

```dart
// day_detail_sheet.dart
final entry = cycles.entryOn(widget.date);
if (entry == null) return;          // ← returns silently, dialog already gone
```

`entryOn` matches with `startDate == day`, and `DateTime.==` compares
microseconds, not calendar days. Elsewhere in this codebase that exact trap has
already bitten (the selected-day pill, `_upsertInMemory`). I expect the lookup
returns null for a start that *is* there, so nothing is deleted and nothing is
reported. I'll prove it with a failing test before touching it.

---

## Part 2 — Ways to help

Your answer: **keep 4–5 cards in the swipe row, and keep "See all"** — because
there are too many.

That resolves the contradiction I raised. It no longer conflicts with the
redesign: the prototype already has a swipe row *and* a See all sheet. The only
change is the card count and card height.

- ❓ You said *"wait i will upload a ss then"* — I'm holding until that arrives.
- Cards currently cut text: "A square of dark chocolate and so…".
  **The box must not cut.** Either cards grow to fit the title, or the row keeps
  a fixed height and nothing is truncated.

---

## Part 3 — the phase guide becomes the centre of Today

This is the big one. Your words: *"from phase guide see what actually each phase
is, that will be how sure is this, there. other phases guide will be linked
there. and from phase guide, move do and don't — do will be in the ways to help
and don't will be 'Ways not to help' or keep a proper wording… food items should
also be in the home screen."*

### What I take that to mean

**One source, two rows.** The phase guide's `Do` list and `Don't` list stop being
buried prose and become the two card rows on Today:

```
Today
  hero (phase dial)
    ↗ ⓘ becomes the PHASE GUIDE, not a confidence sheet
  Ways to help      [4-5 cards, swipe]   ← the guide's "Do" items
  Ways to avoid     [4-5 cards, swipe]   ← the guide's "Don't" items
```

This answers *"i just don't getting how to put there"* for food: food is already
in the guide's Do list, so it arrives on Today automatically, as cards.

And the ⓘ stops being a small confidence dialog: it opens the current phase's
guide — what this phase actually is, what it means, and the confidence — with the
other four phases linked from inside it.

### Open questions

- ❓ **Wording for the second row.** "Ways not to help" reads as if you're
  refusing to help. Options: **"Ways to avoid"** (parallel, and `avoid` is
  already the app's own vocabulary for this), **"What to leave out"**,
  **"Easier on her"**. My pick: **Ways to avoid**.
- ❓ **Is my reading right** that ⓘ = phase guide (replacing "How sure is this?"
  as a separate sheet), with confidence living *inside* it?
- ❓ The guide is four phases × (do + don't). If each row shows 4–5, that's
  roughly 8–10 cards per phase. Does that feel right, or is 4–5 total enough
  with the rest in See all?

### Settings (#6)

You mentioned "✕ button to remove it" — I'm not certain what "it" is; the line
looks like it was cut off by the annotation. ❓ Is the ✕ to dismiss the *privacy
banner*, or something else?

---

## Part 4 — the update checker

You said: *"keep, add user agent to the request header it removes the api limit.
and yes cache too, why not both."*

**I have to correct half of that.** A User-Agent does *not* raise the limit:

- A UA header is **required** — GitHub rejects requests without one. That is a
  different 403 from the one you saw.
- The unauthenticated limit is **60 requests/hour per IP, with or without a UA**.
  The WSL `--update` bug is the same thing: requests carrying *only* a UA still
  share "the 60/hour unauthenticated limit with everything else on the IP".

So a UA won't stop this error. What will:

- **Cache the last result** and only re-check on demand or when the cache is old.
- **Conditional requests with an ETag** — GitHub explicitly does *not* count a
  `304 Not Modified` against the rate limit. That is the real fix.
- Degrade honestly: if it's rate-limited, say so quietly instead of showing a
  failure dialog, since Elara works fully offline anyway.

I'll do UA + cache + ETag. Just don't expect the UA to be the thing that fixed it.

---

## Part 5 — the top bar (#10, #11, #12)

Your answer: **"title, date hide, and transparent."** So:

- Collapsed bar shows the screen title, and **no date** underneath — no peeking
  second line breaking the symmetry.
- No bottom border (that's your "line ruining the UI").
- Fully transparent — the content scrolls behind it, nothing is painted.

I'll need to check this against legibility: a bare title over a busy page can be
unreadable. If it is, the honest fallback is a soft gradient rather than a solid
bar. ❓ Or should it stay fully transparent no matter what?

---

## What I am NOT doing yet

- Not touching code until you confirm Parts 2–5.
- Not changing the Ways card count until your screenshot arrives.
- Not removing or resetting any of your recorded data, ever.

## Order I'd work in

1. The Remove bug — it destroys trust in the app and the cause is known.
2. The five dark-mode sheets — one root cause, high visibility.
3. Top bar (#10, #11, #12).
4. About spacing (#8), update checker (#9), duplicate Settings title (#6).
5. Ways row + card height (after your screenshot).
6. The phase-guide restructure (Part 3) — biggest, last, its own release.

---

# Addendum — the two redesign screenshots (14:33, 14:40)

You showed the redesign running in Chrome next to the app. Two annotations:

> **"My redesign does it this way. Multiple"** (14:33)
> **"Ways to help and yours are totally different, clicking any boxes opens the
> yours"** (14:40)

## What the redesign does that the app does not

**1. The row is full-bleed and the next card really peeks.** In the redesign's
14:33 shot the first card runs from the left screen edge (x≈30) to x≈338 of 393,
and the second card starts at x≈345 — about 48dp visible. The first card is
~78% of the width. Our app at the same row shows **one full-bleed card with no
neighbour**.

**2. A card is not a door to a list.** In the app, tapping *any* card opens the
same "Ways to help today" sheet listing everything. In the redesign the card is
the thing itself — the sheet is what "See all" is for. That is your
"clicking any boxes opens the yours": every card converges on one place.

## The contradiction I cannot resolve by reading code

`proto_ways.dart` on `origin/main` says the card is `constraints.maxWidth * 0.72`
capped at 300, which on a 393dp phone is **283dp with 98dp of the next card
showing**. Your About screen reports **build 33**, which contains that change.

But your Today screenshot shows one card spanning ~92% of the screen with no
neighbour. So either the build on the phone predates it, or a path I have not
found is rendering the row.

**I will not guess.** I'll add a CI widget test that renders `ProtoWays` at 393dp
and asserts a second card is on screen. It passes ⇒ the shipped code is right and
the APK is stale. It fails ⇒ I've reproduced your bug and will fix it there.

## Two more defects visible in these shots

**3. The sheet is white in LIGHT mode too, and its text sits on white.**
`proto_ways.dart` builds its sheet tokens with `ElaraPalette.light` explicitly —
"the sheet is cream paper whatever the app theme is". That is the original cause
of #4, not the hardcoded colour alone. It needs to follow the theme like the
redesign's `bg-card`.

**4. The card cuts the title.** `maxLines: 2, overflow: ellipsis` on the 25pt
title, so "A square of dark chocolate and so…" is truncated. You said the box
must not cut text.

## Answering "how many cards"

There is a hardcoded `int limit = 3` in `CareRecommender.recommend`. It is not a
layout limit — it is the *data* limit, which is why only 2–3 cards exist at all.
Raising it is one number, and it feeds both the row and the sheet.

## Wording

You said "Ways not to help, or keep a proper wording". I'll use **"Ways to
avoid"** — it is parallel with "Ways to help", and `avoid` is already the app's
own word for this kind of item (`CareKind.avoid`, "Better avoided").

---

# Addendum 2 — the card width must be a ratio, not 300 px

You are right, and this corrects my own earlier fix. I wrote:

```dart
final cardWidth = math.min(constraints.maxWidth * 0.72, 300.0);
```

The `300.0` is the redesign's **web** idiom (`max-w-[330px]`) leaking into a
Flutter app. It does not "work for all devices": below ~417dp the ratio decides,
above it the cap does, so on a tablet or in landscape the card silently stops
being a fraction of the screen and becomes a constant. That is why the row looks
right on one device and wrong on another — and it is exactly the thing you keep
having to re-report.

## What the redesign actually measures

From your 14:33 Chrome capture (1080 × 2400):

| | measured | CSS source |
|---|---|---|
| card left | x = 55 | page gutter |
| card right | x ≈ 868 | |
| card width | **813 px = 75.3%** of the screen | `w-[84%] max-w-[330px]` |
| seam gap | ≈ 26 px = 2.4% | `gap-3` (12 px) |
| next card visible | **≈ 17%** | remainder |

So the redesign's own ratio is ~84% with a 330px cap; on a 393dp phone that cap
binds and gives 84%, leaving ~13% of the next card. You asked me to measure the
web and *small it* — so the app uses a smaller fraction.

## The rule I will use

```dart
/// Fraction of the row's width one card takes. A ratio, never a cap: the same
/// number has to describe the card on a 320dp phone, a 393dp phone and an
/// 800dp tablet, and a `max-w` constant cannot do that.
const double kWaysCardWidth = 0.72;
```

- One named constant, used by **both** the card width and the dot-index
  arithmetic (the dots currently recompute the same width separately, which is
  how they drifted apart before).
- No upper cap. On a tablet the row lives inside the centred column, so 0.72 is
  a fraction of *the column*, which is the correct behaviour there too.
- Never truncate the card text (`maxLines: 2, overflow: ellipsis` on the title
  goes; the card grows instead).

## Files this touches — for the other agent

To avoid colliding with anyone working on the redesign, these are the only
files I intend to change for the width work:

- `lib/screens/today/proto_ways.dart` (the row, the card, the sheet)
- `lib/services/care_recommender.dart` (the `limit = 3` default)
- `tool/screenshots/screenshots_test.dart` (a new row-width test)

Nothing under `lib/screens/today/today_screen.dart`'s layout, nothing in
`lib/theme/`, and nothing in `/home/user/elara` (the React prototype).

## Still unanswered from me

- The Settings ✕ — the annotation line was cut off. What should it dismiss?
- Should ⓘ become the phase guide, replacing "How sure is this?" as a separate
  sheet, with the confidence living inside it?

---

# Status board (for whoever is working alongside this)

Last updated with `6aaedf5`.

| Item | State |
|---|---|
| Card width is a ratio, not a 300px cap | **done** — `kWaysCardRatio = 0.72`, `kWaysCardGap = 12`, no cap |
| Row-width regression test (320/393/800dp) | **done** — `test/widgets/ways_row_test.dart`, green |
| The 12 annotated defects (sheets, Remove, top bar, About, updater) | **not started** |
| Ways row: card count, no title truncation, card-is-not-a-door | **not started** |
| Phase-guide restructure (ⓘ → guide, Do/Don't rows) | **not started** |

## Who owns what, to avoid collisions

I am **not** touching:

- `lib/theme/elara_motion.dart`, `lib/widgets/motion.dart`, `proto_hero.dart`,
  or any scroll physics — that is the scroll-feel work.
- `lib/screens/**` beyond `screens/today/proto_ways.dart` and the sheet files
  listed below.

I intend to touch, in this order:

1. `lib/providers/cycle_provider.dart`, `lib/screens/calendar/day_detail_sheet.dart`
   (the Remove bug)
2. `lib/screens/symptoms/symptom_editor.dart`,
   `lib/screens/reminders/care_reminder_editor.dart`,
   `lib/screens/today/log_sheet.dart`, `lib/screens/today/proto_ways.dart`,
   `lib/screens/today/today_screen.dart` (the five white sheets → themed)
3. `lib/widgets/elara_screen.dart` (top bar: no border, no date line, transparent)
4. `lib/screens/settings/about_section.dart`, `lib/services/update_service.dart`
5. `lib/services/care_recommender.dart` (`limit = 3`), `proto_ways.dart` again

## One thing I need from the scroll work

`7fe777a` currently fails both CI and Screenshots on a **RenderFlex overflowed
by 88px on the right, Today tab at 2.0x text scale** (`responsive_test.dart`
lines 362 and 388). That is inside the Today tree, and it is worth fixing before
anything lands on top of it.
