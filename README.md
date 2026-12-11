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

**Download** · [Website](https://mahimmazidul.github.io/elara-app/) · [Docs](docs/) · [Screens](#screens) · [Privacy](docs/PRIVACY_MODEL.md) · [How prediction works](docs/PREDICTION.md)

</div>

---

A calendar can tell you roughly where a cycle is. It cannot tell you how someone
feels, or whether she would rather have company or quiet tonight.

Elara states what it actually knows — the dates it was given — shows how sure it
is with a window instead of a confident single day, and turns the rest into
something a partner can do. The most useful line on the home screen is not the
countdown. It is the one under a suggestion that says *"she told you this"*,
because that is the difference between care and guessing.

Everything stays on one phone, in the app's own storage.

## Contents

- [Ten states, ten answers](#ten-states-ten-answers)
- [Screens](#screens)
- [What it does](#what-it-does)
- [Privacy](#privacy)
- [Install](#install)
- [Develop](#develop)
- [Tests](#tests)
- [Layout](#layout)
- [Where the content comes from](#where-the-content-comes-from)
- [Limits](#limits)
- [The name](#the-name)
- [Questions](#questions)
- [Credits](#credits)

## Ten states, ten answers

Elara is not one screen with one set of advice. It recognises **four cycle
phases** and **six modes** — ten states in total — and "Ways to help" and "Ways
to avoid" are written separately for every one of them. "Rather not say" is a
real state here, not a failure: it is the set written for a woman who has told
the app nothing about her body, and it still has to be useful.

| | State | When the app is in it | The Help row leads with |
| --- | --- | --- | --- |
| ● | **Menstrual** | Bleeding, estimated from recorded starts | Warmth brought to her; the evening taken off her hands |
| ● | **Follicular** | After bleeding, before ovulation | Use the steady week; book the boring things |
| ● | **Ovulation** | The estimated fertile window | The window is a guess, not a fertility test |
| ● | **Luteal** | Before the next period | Expect the dip; sleep is the lever that moves |
| ◐ | **Hormonal contraception** | Pill, implant, injection, hormonal IUD | The bleed is not a cycle — and the typical-use numbers |
| ◐ | **Pregnancy** | Forecasting switched off, reason stated | The first trimester is the tired one; the food rules |
| ◐ | **After a loss** | Forecasting switched off, reason stated | "I'm so sorry" and then stop — never "at least" |
| ◐ | **After a birth** | Forecasting switched off, reason stated | One night feed; food and water where she feeds |
| ◐ | **Paused** | A deliberate stop, history kept | Everything that does not need a forecast |
| ○ | **Rather not say** | No phase, no mode chosen | One specific question; warmth; one thing off her list |

In a phase, her own answers lead the row, because she said them. In a mode, the
written set leads and her saved preferences follow — the screen's job that day is
to explain the state, not to re-offer a preference she set months ago.

## Screens

Every screen the app has, rendered from the running Flutter build over a fixed
fictional dataset. Nothing here is a mockup: these come out of
`tool/screenshots/screenshots_test.dart`, which is run in CI on every push and
commits the result to [`docs/screenshots/`](docs/screenshots). The
[contact sheet](docs/screenshots/contact-sheet.png) is all of them at once.

### Today

The home screen, in each cycle state it can be in. The dial shows where the
cycle is; the moon inside it shows tonight's actual moon.

<p align="center">
<img src="docs/screenshots/today.png" width="200" alt="Today: an estimated-phase dial, a countdown to the next period with its window, and care suggestions labelled with where they came from">
<img src="docs/screenshots/today-menstrual.png" width="200" alt="Today during the menstrual phase">
<img src="docs/screenshots/today-follicular.png" width="200" alt="Today during the follicular phase">
<img src="docs/screenshots/today-ovulatory.png" width="200" alt="Today around ovulation">
<img src="docs/screenshots/today-luteal.png" width="200" alt="Today during the luteal phase">
</p>

### Bodies that are not on a textbook cycle

Prediction switches off with a stated reason rather than guessing, and the
screen keeps its shape while saying so.

<p align="center">
<img src="docs/screenshots/today-paused-after-birth.png" width="200" alt="Today while prediction is paused after a birth">
<img src="docs/screenshots/today-paused-after-loss.png" width="200" alt="Today while prediction is paused after a loss">
<img src="docs/screenshots/today-hormonal-contraception.png" width="200" alt="Today while on hormonal contraception, where phases are not estimated">
</p>

### Guidance and reports

<p align="center">
<img src="docs/screenshots/today-action.png" width="200" alt="The advice section: a personal suggestion, then general guidance for the phase with its sources">
<img src="docs/screenshots/insights.png" width="200" alt="Insights: three rows — cycle length, how steady it is, and how the prediction was made — each summarising before it makes you open it">
</p>

### Calendar

Filled means a recorded day, dashed means a projection, and selecting a day
opens a panel underneath so the space below the grid is never empty.

<p align="center">
<img src="docs/screenshots/calendar.png" width="200" alt="Calendar: a month grid tinted by estimated phase, with a legend and a selected-day panel">
<img src="docs/screenshots/calendar-detail.png" width="200" alt="A calendar day opened into its detail panel">
</p>

### Settings

<p align="center">
<img src="docs/screenshots/settings.png" width="200" alt="Settings: three glass panels of rows, one subject each, every row carrying the line that says whether it needs opening">
<img src="docs/screenshots/settings-cycle-mode.png" width="200" alt="Choosing a cycle mode: textbook, hormonal contraception, paused, or after a loss">
<img src="docs/screenshots/preferences.png" width="200" alt="Preferences: what she likes and how she would rather be supported">
<img src="docs/screenshots/settings-privacy.png" width="200" alt="The privacy page: what is stored, where it lives, and what leaves the device">
<img src="docs/screenshots/about.png" width="200" alt="About: the version, the moon tonight, and the credits">
</p>

### Design vocabulary

<p align="center">
<img src="docs/screenshots/phase-0-primitives.png" width="240" alt="The shared primitives: a segmented control, chip groups, a labelled field, a date picker, and a bottom sheet, all drawn from one vocabulary">
</p>

### Dark

Every screen is drawn from the same tokens, so the dark theme is the same
layouts in a different palette rather than a second design.

<p align="center">
<img src="docs/screenshots/today-dark.png" width="200" alt="Today in the dark theme">
<img src="docs/screenshots/today-action-dark.png" width="200" alt="Today's guidance section in the dark theme">
<img src="docs/screenshots/calendar-dark.png" width="200" alt="Calendar in the dark theme">
<img src="docs/screenshots/settings-dark.png" width="200" alt="Settings in the dark theme">
</p>

### Tablet

The prototype had no wide layout to copy, so the wide layout is designed here:
past 640px the hero puts the dial beside the text, and past 720px the tab bar
becomes a rail.

<p align="center">
<img src="docs/screenshots/tablet.png" width="520" alt="Today on a 1024x768 tablet: a side rail for navigation, and the dial beside the hero text">
</p>

<sub>All images are regenerated automatically: `.github/workflows/screenshots.yml`
runs the renderer, rebuilds the contact sheet from the output, and commits
whatever changed.</sub>

## What it does

- **A phase, with its uncertainty.** Three estimators run on recorded period
  starts — recent mean, recency-weighted mean, dispersion-aware — and agree on a
  date with a window. A short or irregular history widens the window instead of
  hiding it. Cycles from 30 to 120 days are handled; the 28-day default is not
  assumed anywhere.
- **Advice in two layers.** Personal first: what she told you she likes, what she
  reported feeling, what you noticed, what the weather is doing. Then general
  guidance for the phase, each item with its source — WHO on iron and fluids,
  NICE and NHS on cramps and PMS, BIRDEM on what a Bangladeshi plate contains.
  Nothing general can outrank something she actually said.
- **Today is a screen, not a feed.** Hero dial, the countdown, the guidance, then
  three rows — notes, weather, moon and calendars — each opening a page of its
  own. Swipe left or right anywhere on the content to move between tabs.
- **A calendar that admits what it is.** Filled means recorded, dashed means
  predicted, and a day with nothing known shows an em dash rather than a zero.
- **Non-textbook bodies.** Hormonal contraception, pregnancy, loss and a
  deliberate pause each switch prediction off with a stated reason, and keep the
  advice that does not depend on a forecast.
- **Health information, kept apart.** Period pain, heavy bleeding, irregular
  periods, PMS, PMDD, PCOS, endometriosis and pain relief, from dated published
  sources. General guidance, labelled as general on every page.
- **Bangladesh by default.** Heat index rather than air temperature, PM2.5, four
  local seasons, Hijri and nakshatra alongside the Gregorian date, reminder text
  that stays off a lock screen.

## Privacy

One cycle history, on one phone, in the app's own sandbox. Auto Backup is off at
the manifest level, so the history stays where it was written. Export is a
passphrase-encrypted file containing the dates, and one control withdraws consent
and deletes everything. Detail: [`docs/PRIVACY_MODEL.md`](docs/PRIVACY_MODEL.md).

Elara makes two kinds of network request, and no others: a weather forecast for
the district you pick, and an update check you switch on yourself. There is no
account, no analytics and no crash reporting.

## Install

Android 7.0 or newer. Take the APK from
[releases](https://github.com/mahimmazidul/elara-app/releases/latest) and open it;
Play Protect may ask once about installing from outside the store.

| File | Use |
| --- | --- |
| `elara-<version>-universal.apk` | The one to choose if you are unsure |
| `elara-<version>-arm64-v8a.apk` | 64-bit phones, including your current one |
| `elara-<version>-armeabi-v7a.apk` | Older 32-bit phones |

## Develop

```bash
flutter pub get
flutter test                 # the whole suite, no device needed
flutter analyze
flutter run
```

`tool/check_manifest.py` asserts the manifest, the privacy controls, the cutout
mode and the launch colour; CI runs it alongside the tests, the font check and
the screenshot suite. Prediction methodology and its calibration:
[`docs/PREDICTION.md`](docs/PREDICTION.md),
[`docs/PREDICTION_CALIBRATION.md`](docs/PREDICTION_CALIBRATION.md).

## Tests

CI runs the whole suite on every push, in four shards, plus three emulators
(API 29, 33, 35) that install the debug APK and drive it on a real Android
system. A few suites are worth knowing about by name, because each one exists
after a specific thing broke:

| Suite | What it pins |
| --- | --- |
| `test/screens/move_date_test.dart` | Move date, end to end — it opens the sheet, taps a day, and asserts the **database row** moved, in light and dark |
| `test/widgets/ways_to_avoid_test.dart` | All ten states have help and avoid copy, and the contraception and loss sets say the things they exist for |
| `test/content/claims_test.dart` | No screen promises what the engine cannot deliver, and no screen boasts about absences it never had |
| `test/data/consent_schema_test.dart` | The consent log survives a schema upgrade without duplicating a cycle |

Policy for what belongs in the suite: [`docs/TESTING_POLICY.md`](docs/TESTING_POLICY.md).

## Layout

| Path | What lives there |
| --- | --- |
| `lib/screens/` | One folder per tab, plus the sub-pages behind them |
| `lib/widgets/` | `ElaraGlass`, `ElaraSubPage`, `PhaseDial`, `ElaraListRow`, primitives |
| `lib/theme/` | Palettes, type scale, spacing, motion |
| `lib/data/` | Schema, models, the health content shelf, `ways_copy.dart` |
| `lib/services/` | Prediction bridge, backup, notifications, care recommender |
| `elara-core/` | The prediction and action engine, a separate Dart package |
| `test/` | The suites above, plus the renderers and the text-scale sweeps |
| `tool/` | Screenshot renderer, device capture scripts, manifest checks |

## Where the content comes from

The health copy is not improvised. Every card that makes a claim carries the
leaf it came from, and the row shows that leaf in the footer rather than a mood
label. The sources used across `lib/data/`:

| Source | Used for |
| --- | --- |
| **NHS** | Period pain and warmth, PMS and PMDD, iron and anaemia, pregnancy food rules, sickness, hyperemesis, bleeding after birth, postnatal depression, vulval care (plain water, no douching) |
| **ACOG** | The fertile window and trying to conceive, mittelschmerz, what to say after a loss |
| **WHO** | Contraceptive effectiveness, the HIV point about condoms, emergency contraception, and that modern methods do not cause infertility |
| **CDC** | The 24-hour missed-pill clock and the backup rule |
| **Tommy's** | Supporting someone after a loss — never open with "at least" |
| **NICE** | Cramps and premenstrual symptoms |
| **BIRDEM** | What a Bangladeshi plate contains |
| **The 200-women thread** | The attributed first-person source for the "ask, then follow her answer" cards |

Where the app does not have a sourced answer it says so, and where the question
is contraception or a diagnosis it points to a clinician.

## Limits

Elara is a record and an estimate built from it. It works from the dates you
log, which is the whole of its input, and where contraception or a diagnosis is
the question it points you to a clinician: a fertile window guessed from a
calendar makes no day safe, and the app says so where it matters.

## The name

Elara is a mortal woman in Greek myth — daughter of Orchomenus, mother of the
giant Tityos by Zeus — who carried her child hidden beneath the earth. That is
the whole of the classical material, and it says nothing about the moon,
fertility or the body; she is not a lunar goddess in any ancient source, though a
moon of Jupiter carries her name. The name here is a modern, open reading of one
thing the two share: something carried quietly, for a long time, by someone else.
The moon in the interface is a motif for that rhythm, not a claim about the myth.

## Questions

**Where is my data kept?**
On this phone, in the app's own storage. Elara makes two kinds of request: a
weather forecast for the district you pick, and an update check you switch
on yourself. Auto Backup is off at the manifest level, so the history stays where
it was written; moving it to another phone is the encrypted export you run.

**How accurate is the estimate?**
It depends entirely on the history. Three estimators run on your recorded period
starts and the app shows the window they agree on — a steady history gives a day
or two, an irregular one gives a week, and a history too short to say anything
gets an explanation rather than an invented date. It is arithmetic on the dates
you log, and where contraception is the question it points you to a clinician.
Method and calibration: [`docs/PREDICTION.md`](docs/PREDICTION.md).

**What if I am on the pill, pregnant, or have just given birth?**
You tell it once and it stops forecasting, with the reason on the home screen.
Pills, implants, injections and hormonal IUDs stop ovulation, so there is no
cycle to estimate. Everything that does not depend on a forecast — notes,
reminders, health information — stays.

**Is it only for couples?**
No. It is written for one person to use, and the partner-facing suggestions are a
layer on top rather than the point. Alone it is a cycle log that refuses to
pretend to certainty; used together, the suggestions are a way of being useful
without asking someone to explain herself every evening.

**Can I get my data out?**
As one encrypted file under a passphrase you choose, containing the dates and
nothing else. Restore puts it back on the same or a new phone. One button
withdraws consent and deletes everything on this one.

**Why Bangla fonts and Hijri dates?**
Because the phone it is written for is in Bangladesh. Heat index matters more
than air temperature for most of the year, and a calendar showing Hijri and
nakshatra beside the Gregorian date is normal here rather than exotic. The
prediction does not change either way.

**Why not the Play Store?**
A listing would need a developer account ($25 one-time fee), a review queue
and a data-safety form to say what this page says: nothing is collected. I'm
not paying $25 to distribute a free app that collects nothing. The APK is
built from the same source, signed, and published on the releases page.

## Credits

Built by [Md. Mazidul Islam Mahim](https://github.com/mahimmazidul).
Typeface: [Hind Siliguri](https://fonts.google.com/specimen/Hind+Siliguri) (SIL OFL).
Ideas and prior art: OpenCiclo (Apache-2.0), Flowlytics (AGPL-3.0), DRIP.

The algorithm was not tested with a partner — I don't have a wife or girlfriend right now,
so the suggestions are written from reading, not from shared nights. If you use it with
someone, tell me what the screen got right and what it missed.
The prediction engine is `elara-core`, Elara's own ensemble, developed from
OpenCiclo and Flowlytics as upstream sources.
Licensed [AGPL-3.0](LICENSE).
