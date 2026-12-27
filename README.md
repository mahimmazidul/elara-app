<div align="center">

<img src="docs/icon.png" width="112" height="112" alt="Elara's app icon: a warm white crescent moon with a small gold circle beside it, on a deep plum background">

# Elara

**A quiet Android companion for understanding a menstrual cycle and supporting the person living it.**

[![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)](#install)
[![Latest release](https://img.shields.io/github/v/release/mahimmazidul/elara-app?label=release&color=D4956A)](https://github.com/mahimmazidul/elara-app/releases/latest)
[![CI](https://github.com/mahimmazidul/elara-app/actions/workflows/ci.yml/badge.svg)](https://github.com/mahimmazidul/elara-app/actions/workflows/ci.yml)

**[Download](https://github.com/mahimmazidul/elara-app/releases/latest)** · [Website](https://mahimmazidul.github.io/elara-app/) · [Screens](#screens) · [Privacy](docs/PRIVACY_MODEL.md) · [Docs](docs/)

</div>

---

Elara turns recorded period dates into a clear view of the cycle, an estimate
with its range, and practical suggestions for the day. The home screen brings
those together: where she is in the cycle, what is coming, and what would help
tonight.

Your history stays in the app's storage on your phone. An encrypted export
moves it to another device when you choose.

## Screens

These are captures of the running app with a fixed fictional history. The
gallery is generated from the same screenshot manifest used by CI.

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
<img src="docs/screenshots/today-hormonal-contraception.png" width="200" alt="On hormonal contraception: the home screen explains the cycle mode and keeps daily guidance in view.">
<img src="docs/screenshots/today-paused-after-birth.png" width="200" alt="After a birth: the home screen keeps the day's guidance and records in view.">
<img src="docs/screenshots/today-paused-after-loss.png" width="200" alt="After a loss: a quiet home screen with the day's guidance and records.">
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

<sub>The gallery and its pictures refresh together in
[`.github/workflows/screenshots.yml`](.github/workflows/screenshots.yml).</sub>

## What it does

- **A clear daily view.** The home screen shows the estimated phase, the cycle
  day, the next-period window, and useful guidance for the day.
- **Guidance with a source.** Personal preferences and observations come first;
  general care information follows with its source attached.
- **A calendar that shows its work.** Recorded days, projected days, and the
  estimated phase are visible together, and each day opens into its own details.
- **Support for different circumstances.** Hormonal contraception, pregnancy,
  loss, and a deliberate pause each have a cycle mode with appropriate guidance.
- **Bangla and local context.** Bangla type, local seasons, heat index, and
  Hijri or nakshatra dates sit alongside the Gregorian calendar.

## Privacy

Elara keeps cycle history in the app's own storage on your phone. Export creates
a passphrase-encrypted file containing the dates. The privacy control withdraws
consent and deletes the stored history. See the [privacy model](docs/PRIVACY_MODEL.md)
for the storage and network details.

Weather and update checks use the network when they are enabled.

## Install

Android 7.0 or newer. Download the APK from
[releases](https://github.com/mahimmazidul/elara-app/releases/latest) and open it.
Android may ask you to confirm installation from outside the Play Store.

### Two releases from one source

The tree builds twice. `partner` is the record one person keeps about someone
they care for, and the advice is addressed to that person. `herself` is a woman's
own record, where the same pages and the same sources speak to her instead of
about her. Neither is a stripped-down version of the other: the screens, the
physiology and the citations are shared, and both install under the name Elara
with separate databases, separate reminders, and no path between them.

| File | Use |
| --- | --- |
| `elara-<version>-arm64-v8a.apk` | 64-bit phones, including most current devices |
| `elara-<version>-armeabi-v7a.apk` | Older 32-bit phones |
| `elara-<version>-universal.apk` | One package that fits everything |
| `elara-herself-<version>-arm64-v8a.apk` | Her build, on a current phone |
| `elara-herself-<version>-universal.apk` | Her build, one package for any device |

## Using Elara well

Elara's estimates support everyday planning. A clinician should guide
contraception or a diagnosis. The app explains when there is too little history
for a useful estimate and keeps the recorded days available while that changes.

## Questions

**Where is my data kept?**

In the app's own storage on your phone. The encrypted export is the way to move
it to another device.

**How accurate is the estimate?**

It depends on the recorded history. Elara shows the range its estimators agree
on and explains when the history is too short for a useful answer. The method
and calibration are in [`docs/PREDICTION.md`](docs/PREDICTION.md).

**What if I am on the pill, pregnant, or have just given birth?**

Choose the corresponding cycle mode. Elara keeps the daily records and guidance
in view while Elara holds the forecast for that situation.

**Does Elara work for one person?**

Yes. The partner-facing suggestions add a layer of practical support when two
people are sharing the care.

**Can I get my data out?**

Use the encrypted export under a passphrase you choose. Restore puts the dates
back on the same phone or a new one. The privacy control can also delete the
stored history.

## For developers

<details>
<summary>Commands, architecture, and QA</summary>

```bash
flutter pub get
flutter test
flutter analyze
flutter run --flavor partner
```

| Path | Contents |
| --- | --- |
| `lib/screens/` | Tabs and the pages behind them |
| `lib/widgets/` | Shared screens, bars, cards, and UI primitives |
| `lib/theme/` | Palettes, type, spacing, motion, and system-bar styling |
| `lib/data/` | Storage models and health content |
| `lib/services/` | Prediction, backup, notifications, and recommendations |
| `test/` | Widget, provider, responsive, and regression suites |
| `tool/` | Screenshot renderers, device capture, and workflow checks |
| `third_party/material_ui/` | Vendored UI kit and its documented patch |

CI runs the test shards, calendar checks across time zones, and Android device
jobs. The [QA scenario matrix](docs/QA_SCENARIOS.md) records what each scenario
pins automatically and what needs a device session. Screenshot generation and
the README gallery have one workflow; the [testing policy](docs/TESTING_POLICY.md)
and [prediction method](docs/PREDICTION.md) hold the implementation detail.

</details>

## Credits

Built by [Md. Mazidul Islam Mahim](https://github.com/mahimmazidul). Typefaces:
[Hind Siliguri](https://fonts.google.com/specimen/Hind+Siliguri) and
[Newsreader](https://fonts.google.com/specimen/Newsreader), both under the SIL
Open Font License. Ideas and prior art: OpenCiclo, Flowlytics, and DRIP. The
prediction engine, `elara-core`, uses those upstream sources.

Elara is named for a figure in Greek myth; the moon in the interface is a motif
for the cycle. The care suggestions are written from published reading and
feedback from people using the app.

Licensed [AGPL-3.0](LICENSE).
