<div align="center">

<img src="docs/icon.png" width="112" height="112" alt="Elara's app icon: a warm white crescent moon with a small gold circle beside it, on a deep plum background">

# Elara

**A quiet Android companion for understanding a menstrual cycle, and for caring
about the person living it.**

[![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)](#install)
[![Flutter](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![License: AGPL-3.0](https://img.shields.io/badge/license-AGPL--3.0-blue.svg)](LICENSE)
[![Latest release](https://img.shields.io/github/v/release/mahimmazidul/elara-app?label=release&color=D4956A)](https://github.com/mahimmazidul/elara-app/releases/latest)
[![CI](https://github.com/mahimmazidul/elara-app/actions/workflows/ci.yml/badge.svg)](https://github.com/mahimmazidul/elara-app/actions/workflows/ci.yml)

**[Download](https://github.com/mahimmazidul/elara-app/releases/latest)** · [Website](https://mahimmazidul.github.io/elara-app/) · [Screens](#screens) · [Privacy](docs/PRIVACY_MODEL.md) · [Docs](docs/)

</div>

---

Elara reads a cycle from the dates it is given and turns it into two things:
a clear picture of where the cycle is, and specific, kind things a partner
can do this week. The home screen answers the question the evening actually
asks: what would help tonight.

The estimate comes with its own honesty. Three estimators run over the
recorded dates and agree on a window, so a steady history gives a day or two
and an irregular one gives a range you can see. Where the app knows nothing,
it says so and stays useful.

Everything stays on one phone, in the app's own storage. There is no account
and no analytics.

## Screens

Every screen below comes out of the running Flutter build over a fixed
fictional dataset. One [contact sheet](docs/screenshots/contact-sheet.png)
shows all of them at once.

<!-- screens:start -->

### Today

<p align="center">
<img src="docs/screenshots/today.png" width="200" alt="The home screen. Where she is in the cycle, how long until the next period, and what to do today.">
<img src="docs/screenshots/today-menstrual.png" width="200" alt="During her period: pacing, warmth, and the evening taken off her hands.">
<img src="docs/screenshots/today-follicular.png" width="200" alt="The steady week after bleeding, when the plan gets made.">
</p>

<p align="center">
<img src="docs/screenshots/today-ovulatory.png" width="200" alt="Around ovulation, with the fertile window shown as a guess with a margin.">
<img src="docs/screenshots/today-luteal.png" width="200" alt="The days before the next period, when the dip arrives on schedule.">
</p>

### Bodies that follow their own calendar

<p align="center">
<img src="docs/screenshots/today-hormonal-contraception.png" width="200" alt="On hormonal contraception: forecasting rests, and the screen says why.">
<img src="docs/screenshots/today-paused-after-birth.png" width="200" alt="After a birth: no countdowns invented, one thing to do today.">
<img src="docs/screenshots/today-paused-after-loss.png" width="200" alt="After a loss: the screen holds space and asks nothing.">
</p>

### Guidance

<p align="center">
<img src="docs/screenshots/today-action.png" width="200" alt="Ways to help: what she asked for leads, the general guidance for the phase follows with its sources.">
<img src="docs/screenshots/today-avoid-row.png" width="200" alt="Ways to avoid: the rows that keep a caring gesture from landing wrong.">
<img src="docs/screenshots/ways-sheet-dark.png" width="200" alt="The full list for the day, opened.">
</p>

### Calendar

<p align="center">
<img src="docs/screenshots/calendar.png" width="200" alt="Filled days are recorded, dashed days are projections. Colour shows the estimated phase.">
<img src="docs/screenshots/calendar-detail.png" width="200" alt="A day opened: what is recorded for it, and what to do with it.">
<img src="docs/screenshots/date-sheet.png" width="200" alt="Picking a date. Any date in any year; the calendar goes there.">
</p>

### Knowing how sure

<p align="center">
<img src="docs/screenshots/how-sure.png" width="200" alt="&quot;How sure is this?&quot; Every prediction carries its window, and this sheet explains the window.">
<img src="docs/screenshots/insights.png" width="200" alt="Insights: how long her cycles run, how steady they are, and how the estimate was made.">
</p>

### Settings and privacy

<p align="center">
<img src="docs/screenshots/settings.png" width="200" alt="Settings, grouped by subject. Every row says what it holds before it is opened.">
<img src="docs/screenshots/settings-cycle-mode.png" width="200" alt="Choosing how the app reads the cycle: estimate from recorded history, or pause.">
<img src="docs/screenshots/settings-privacy.png" width="200" alt="Privacy and data: what is stored, where it lives, and the one control that deletes everything.">
</p>

<p align="center">
<img src="docs/screenshots/preferences.png" width="200" alt="Preferences: what she likes and how she would rather be supported.">
<img src="docs/screenshots/about.png" width="200" alt="About: the version, the moon tonight, and the credits.">
</p>

### Dark, wide, and the vocabulary

<p align="center">
<img src="docs/screenshots/today-dark.png" width="200" alt="Today after dark.">
<img src="docs/screenshots/today-action-dark.png" width="200" alt="Guidance after dark.">
<img src="docs/screenshots/calendar-dark.png" width="200" alt="Calendar after dark.">
</p>

<p align="center">
<img src="docs/screenshots/settings-dark.png" width="200" alt="Settings after dark.">
<img src="docs/screenshots/how-sure-dark.png" width="200" alt="The certainty sheet after dark.">
<img src="docs/screenshots/tablet.png" width="520" alt="A tablet or a folded-open screen: the dial sits beside the words, and the tabs move to a side rail.">
</p>

<p align="center">
<img src="docs/screenshots/phase-0-primitives.png" width="240" alt="The shared parts every screen is built from.">
</p>

<!-- screens:end -->

<sub>Every image regenerates in CI on the same toolchain the tests run on, in
one pass that also refreshes this page: `.github/workflows/screenshots.yml`.</sub>

## What it does

- **A phase, with its window.** Three estimators run on recorded period starts:
  recent mean, recency-weighted mean, dispersion-aware. They agree on a date
  range, and the range is shown. Cycles from 30 to 120 days are handled.
- **Advice in two layers.** Personal first: what she said she likes, what she
  reported feeling, what you noticed, what the weather is doing. Then general
  guidance for the phase, each item carrying its source: WHO on iron and
  fluids, NICE and NHS on cramps and PMS, BIRDEM on what a Bangladeshi plate
  contains. What she said always leads.
- **One screen a day.** Hero dial with tonight's real moon, the countdown,
  the guidance, then three rows of detail: notes, weather, moon and calendars.
  Tabs move by swipe as well as tap.
- **A calendar that shows its work.** Filled days are recorded, dashed days
  are projected, and each day's panel says which is which.
- **Care for every situation.** Hormonal contraception, pregnancy, loss and
  a deliberate pause each get their own written state with the reason on the
  home screen. "Rather not say" is a real state with its own guidance.
- **Health information on a separate shelf.** Period pain, heavy bleeding,
  irregular periods, PMS, PMDD, PCOS, endometriosis and pain relief, each
  card dated and sourced, labelled as general information on every page.
- **Built for Bangladesh, usable anywhere.** Heat index instead of air
  temperature, PM2.5, four local seasons, Hijri and nakshatra beside the
  Gregorian date, Bangla typeset with shaped conjuncts, and reminder text
  that stays off the lock screen.

## Privacy

One cycle history, on one phone, in the app's own sandbox. Auto Backup is off
at the manifest level, so the history stays where it was written. Export is a
passphrase-encrypted file containing the dates. One control withdraws consent
and deletes everything. Detail: [`docs/PRIVACY_MODEL.md`](docs/PRIVACY_MODEL.md).

Elara makes two kinds of network request: a weather forecast for the district
you pick, and an update check you switch on yourself.

## Install

Android 7.0 or newer. Take the APK from
[releases](https://github.com/mahimmazidul/elara-app/releases/latest) and open it;
Play Protect may ask once about installing from outside the store.

| File | Use |
| --- | --- |
| `elara-<version>-universal.apk` | The one to choose if you are unsure |
| `elara-<version>-arm64-v8a.apk` | 64-bit phones, including your current one |
| `elara-<version>-armeabi-v7a.apk` | Older 32-bit phones |

## Limits

Elara is a record and an estimate built from it. Its input is the dates you
log. Where contraception or a diagnosis is the question, it points you to a
clinician: a fertile window guessed from a calendar makes no day safe, and
the app says so where it matters.

## Questions

**Where is my data kept?**
On this phone, in the app's own storage. Two requests leave it: a weather
forecast for the district you pick, and an update check you switch on
yourself. Moving to a new phone is the encrypted export you run.

**How accurate is the estimate?**
It depends entirely on the history. Three estimators run on your recorded
period starts and the app shows the window they agree on: a steady history
gives a day or two, an irregular one gives a week, and a history too short
to say anything gets an explanation. Method and calibration:
[`docs/PREDICTION.md`](docs/PREDICTION.md).

**What if I am on the pill, pregnant, or have just given birth?**
You tell it once and it stops forecasting, with the reason on the home
screen. Pills, implants, injections and hormonal IUDs stop ovulation, so
there is no cycle to estimate. Notes, reminders and health information keep
working.

**Is it only for couples?**
It works for one person. The partner-facing suggestions sit on top as a
layer: alone, it is a cycle log with honest estimates; together, the
suggestions are a way of being useful without asking someone to explain
herself every evening.

**Can I get my data out?**
As one encrypted file under a passphrase you choose, containing the dates
and nothing else. Restore puts it back on the same or a new phone. One
button withdraws consent and deletes everything on this one.

**Why Bangla fonts and Hijri dates?**
The phone it is written for is in Bangladesh. Heat index matters more than
air temperature for most of the year here, and a calendar showing Hijri and
nakshatra beside the Gregorian date is normal here.

**Why is it an APK and the Play Store costs $25?**
A Play listing would need a developer account at 25 dollars one time, a
review queue, and a data-safety form to say what this page says. The APK is
built from the same source, signed, and published on the releases page.

## The name

Elara is a mortal woman in Greek myth: daughter of Orchomenus, mother of the
giant Tityos, who carried her child hidden beneath the earth. A moon of
Jupiter carries her name. The classical material says nothing about moons,
fertility or the body, and the name here is a modern reading of one thing the
two share: something carried quietly, for a long time, by someone else. The
moon in the interface is a motif for that rhythm.

## For developers

```bash
flutter pub get
flutter test                 # the whole suite, no device needed
flutter analyze
flutter run
```

| Path | What lives there |
| --- | --- |
| `lib/screens/` | One folder per tab, plus the sub-pages behind them |
| `lib/widgets/` | `ElaraGlass`, `ElaraSubPage`, `PhaseDial`, `ElaraListRow`, primitives |
| `lib/theme/` | Palettes, type scale, spacing, motion, the system-bar style |
| `lib/data/` | Schema, models, the health content shelf, `ways_copy.dart` |
| `lib/services/` | Prediction bridge, backup, notifications, care recommender |
| `elara-core/` | The prediction engine, a separate Dart package, pinned to a commit |
| `test/` | The suites, the renderers, the text-scale and window-size sweeps |
| `tool/` | Screenshot renderer, device capture scripts, manifest and pin checks |
| `third_party/material_ui/` | The UI kit, vendored with one patch ([why](third_party/material_ui/PATCHES.md)) |

CI runs the whole suite on every push in four shards, plus the calendar suite
in four timezones (`.github/workflows/date-zones.yml`), plus three emulators
(API 29, 33, 35) that install the debug APK and drive it. A few suites earn
their names:

| Suite | What it pins |
| --- | --- |
| `test/screens/move_date_test.dart` | Move date end to end: it opens the sheet, taps a day, and asserts the **database row** moved, in light and dark |
| `test/widgets/ways_to_avoid_test.dart` | All ten states have help and avoid copy, and the contraception and loss sets say the things they exist for |
| `test/content/claims_test.dart` | Screen copy makes no promise the engine cannot deliver, and keeps the house voice |
| `test/widgets/system_ui_stability_test.dart` | One writer for the status and navigation bars, so they cannot strobe again |
| `test/data/consent_schema_test.dart` | The consent log survives a schema upgrade without duplicating a cycle |

What belongs in the suite: [`docs/TESTING_POLICY.md`](docs/TESTING_POLICY.md).
Prediction methodology: [`docs/PREDICTION.md`](docs/PREDICTION.md) and
[`docs/PREDICTION_CALIBRATION.md`](docs/PREDICTION_CALIBRATION.md).

### Where the content comes from

Every card that makes a claim carries the source it came from.

| Source | Used for |
| --- | --- |
| **NHS** | Period pain and warmth, PMS and PMDD, iron and anaemia, pregnancy food rules, sickness, hyperemesis, bleeding after birth, postnatal depression, vulval care |
| **ACOG** | The fertile window and trying to conceive, mittelschmerz, what to say after a loss |
| **WHO** | Contraceptive effectiveness, emergency contraception |
| **CDC** | The 24-hour missed-pill clock and the backup rule |
| **Tommy's** | Supporting someone after a loss |
| **NICE** | Cramps and premenstrual symptoms |
| **BIRDEM** | What a Bangladeshi plate contains |
| **The 200-women thread** | The attributed first-person source for the "ask, then follow her answer" cards |

## Credits

Built by [Md. Mazidul Islam Mahim](https://github.com/mahimmazidul).
Typeface: [Hind Siliguri](https://fonts.google.com/specimen/Hind+Siliguri) (SIL OFL),
with [Newsreader](https://fonts.google.com/specimen/Newsreader) for display.
Ideas and prior art: OpenCiclo (Apache-2.0), Flowlytics (AGPL-3.0), DRIP. The
prediction engine, `elara-core`, was developed from OpenCiclo and Flowlytics as
upstream sources.

The suggestions are written from reading, and the author has no partner to
test them on. If you use it with someone, tell me what the screen got right
and what it missed.

Licensed [AGPL-3.0](LICENSE).
