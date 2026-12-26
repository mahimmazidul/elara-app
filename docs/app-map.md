# Elara Flutter app map

## Scope and evidence

This is a map of the **Flutter app only**: `lib/`, the Android shell in `android/`, `test/`, and the app screenshot/device harnesses in `tool/`. The website is excluded.

- Reviewed repository HEAD: `0302139` (`chore: refresh screenshots and the README gallery [skip ci]`). That commit changes documentation images only; the app source is identical to `50ada73` (`fix: keep full-bleed cards inside rail viewports`).
- App version in `pubspec.yaml`: **3.5.24+169**. Android: `minSdk 24` (Android 7.0), `targetSdk 36`, `compileSdk 37`.
- This document is a static source inventory plus a review of the existing CI/render/device evidence. No new full Flutter test run was performed for this map.
- Before creating this map, the tracked source tree was clean except for the pre-existing untracked `web/src/assets/shots/`; that directory is outside this app-only request.

## 1. Startup, entry points, and navigation

### Process and data entry

1. Android launches the single `MainActivity` (`com.mahimmazidul.elara.MainActivity`, `singleTop`). It draws edge-to-edge with transparent system bars.
2. `lib/main.dart:main()` registers the debug-only verification channel and runs `ElaraApp`.
3. `ElaraApp` installs providers for the database, notifications/backup/care services, consent, settings, cycles, preferences, symptoms, reminders, updates, climate, and the derived prediction provider.
4. `MaterialApp.home` is `ConsentGate`. The gate either shows a consent/upgrade screen, a storage-error/retry screen, a loading placeholder, or the four-tab `RootScaffold`.
5. On resume, the root refreshes the notification schedule and the prediction provider checks the calendar day/refreshes. A shell-owned minute ticker handles midnight while the app remains open. Startup update checking runs only when enabled and due.

### Consent gate states

| State | What the user sees / does |
| --- | --- |
| `unknown`, loading | Blank scaffold while the consent record is read. |
| `unknown`, read failed | “Elara could not open its data” with **Try again**. |
| `notAsked` | First-launch consent invitation: local storage, a shared decision, and withdrawal/deletion. **She knows, and this is fine** records consent and opens the app. |
| `legacyAcknowledgementDue` | Existing cycle dates but no consent record. **We have talked about it** records a legacy acknowledgement; **Delete the records instead** opens a confirmation dialog and can revoke/delete. |
| `granted` | Opens `RootScaffold`. |
| `revoked` | Explains that data was deleted and offers **Start again**. |

Grant and acknowledgement actions are appended to the consent history. Revocation resets app data and then writes a revoked record. Both the Settings withdrawal flow and the legacy gate’s delete path call `cancelEverything()` before revocation, cancelling pending notifications and the background reschedule alarm first.

### Root tabs and gestures

`RootScaffold` has four kept-alive tabs in a `PageView`:

1. **Today** — `TodayScreen`
2. **Calendar** — `CalendarScreen`
3. **Insights** — `InsightsScreen`
4. **Settings** — `SettingsScreen`

Both navigation layouts expose the same four destinations and a raised centre **Log** action:

- **Phone/short layout:** floating bottom card; horizontal swipes change tabs.
- **Rail layout:** side `NavigationRail`; the same `PageView` remains the tab surface.
- Tab taps and swipes update the selected index. There is no tab-history stack or “back to previous tab” behaviour.
- A left-edge handler in the root body calls `Navigator.maybePop()`. Pushed pages are above that root body; pushed-page edge-back behaviour is not covered by a matching gesture test.
- `ShellNavigatorObserver` drives the root parallax/dim for pushed `PageRoute`s. Popup routes such as dialogs and bottom sheets are deliberately excluded.

### Route mechanism

There is **no `MaterialApp.routes` table**. Navigation is imperative through `Navigator.push`.

Only these route-setting names are assigned through `elaraRoute`:

- `medical`
- `medical/{topic.id}`
- `preferences`
- `reminders`
- `symptoms`

`elaraRoute` uses a fade/slide transition and zero-duration transitions when reduced motion is requested. Other pushed pages use ordinary `MaterialPageRoute` and are unnamed.

There are **20 reachable root/pushed feature screens**, plus the consent gate and its states. The route inventory is below.

## 2. Root screens

### Today — `lib/screens/today/today_screen.dart`

`TodayScreen` selects one of five states:

| State | Content / entry points |
| --- | --- |
| Loading cycles or prediction | Small centred progress indicator. |
| No recorded cycles | `OnboardingCard`: typed date plus an inline month calendar, future-date validation, **Confirm**, and **Read the phase guide**. This is separate from the initial consent gate. |
| Prediction unavailable / insufficient history | “Not enough history yet,” the last recorded start when available, the error/empty explanation, and **Read the phase guide**. |
| Predicting with a result | Full Today content described below. |
| A non-predicting cycle mode | `QuietToday`: mode explanation, personal/written care cards, mode-specific avoid guidance, day notes, climate/lunar strips, and a route back to prediction through Settings. |

Populated Today contains:

- Scrolling title/date header and a compact title that fades in while scrolling.
- Pull-to-refresh for prediction and climate.
- `ProtoHero`: phase, countdown/late state, history-quality notes, and an info button. The phase it shows is decided by `heroPhaseLabel`/`heroPhaseKey` in `lib/utils/phase_timeline.dart`, and the rest of Today uses the same key. The bound is derived, not chosen: `PhaseClassifier` models ovulation at `cycleLength - 14`, so the estimate is itself 14 days past ovulation, and the luteal phase only runs to about 16-17 (ASRM: 12-14 typical, 11-17 range). Hence `latePhaseGraceDays = maxNormalLutealDays - modelledLutealDays` — **two days** past the estimate, inside which the hero reads **Luteal** with the count carrying "due today"/"N days late". Past it the hero reads **Period late** under the key `late`, which is a state rather than a phase: no phase colour and no `partnerPhaseFor` name. **Her own answer shortens that window.** `heroPhaseKey`/`heroPhaseLabel` take `attestedAbsent` — true while `SettingsProvider.periodAbsentAsOf` still matches the estimate on screen — and then the grace window is gone entirely: from the day after the estimate the hero reads **Period late**, because a report from the person whose body it is outranges a population bound. The due day is still not late (a period due today that has not started this morning is normal), and with nothing recorded the constant decides alone. The reason for the short bound is that a period which fails to arrive usually means **late or absent ovulation**, i.e. the extra days belong to the follicular half — so calling them luteal pointed at the wrong half of the cycle, the half where the fertile window may still be open. Neither state prints the engine's "Not classified", and no date prints "Luteal" indefinitely.
- `PeriodConfirmCard` on the due day through three days late while predicting. **Yes** records today and refreshes the prediction. **Not yet** is now written down (`period_absent_on` + `period_absent_about` in the settings table) instead of living in a private bool: she is not asked twice in the day she answered, and a week later the observation is stale so the app asks again — while someone who never answered is still never chased. The pair is read back only while `about` names the estimate currently on screen, so logging a period start retires the answer by itself, with no cleanup anywhere. That stored answer is also what drives the hero above. `PeriodConfirmCard.owed` gates it, not `shouldShow`, which was true forever.
- `ProtoWays`: horizontally swiped, full-bleed care cards combining personal answers/symptoms/weather with written phase or mode guidance. Its see-all action opens a bottom sheet. Cards are `PhaseCard`s (`lib/widgets/primitives.dart`): a phase-tinted fill with a 3dp phase rail and the phase written in words, because testers could not identify phases by colour alone.
- `ProtoAvoid` and `ProtoFoods` for known cycle phases **and for `late`**. Both rows used to be gated on `ElaraTheme.isCyclePhase`, which silently deleted them the day the hero stopped naming a phase — so the page whose advice matters most was the one left with an empty heading. `late` has its own written set in `lib/data/ways_copy.dart` (test timing, folic acid, pennyroyal, alcohol, energy deficit; cited to Mayo Clinic, CDC, NHS and the Poison Control/NEJM case literature), and its kitchen rows live there too rather than in `partnerPhases`, because a fifth entry there would hand the partner guide a tab it has no page for. Its **See all** link is suppressed for the same reason.
- `More for you`: up to two `PhaseCard`s on Today itself, chosen for the phase and carrying a line of the advice on the card, with a **See all** action to `PartnerTopicsScreen`. `selectPartnerTopics` orders them per phase (`partnerPhaseTopicOrder`: bleeding leads with the bath, every other phase leads with contraception) and prints why, unless a life state (recent loss, recent birth, hormonal contraception) overrides the phase. The `late` state is ordered separately (`partnerLateTopicOrder`/`partnerLateTopicReason`) and leads the pregnancy question, because a late period most often means the estimated window moved rather than closed.
- `ProtoPeeks`: three tiles opening **Notes**, **Weather**, and **Moon and calendars**.
- Phase/mode-specific disclaimers.

Additional Today entry points:

- Hero info → **How sure is this?** bottom sheet.
- Ways/avoid/guide links → `PartnerGuideScreen`.
- Onboarding and quiet/insufficient-history states → `PartnerGuideScreen`.
- `DayNotes` on quiet Today → symptom and care-reminder editors.

### Calendar — `lib/screens/calendar/calendar_screen.dart`

- Month navigation with previous/next and **Back to today** when away from the current month.
- Recorded days versus projected days, phase colours, symptom/reminder markers, and a legend.
- Header action **Period start** opens the shared date sheet and saves a new start.
- Header layout stacks the action below the title above 1.35× text scale or below 300 dp; calendar cells grow with text scale.
- Tapping a day updates an **inline day panel** beneath the grid. It shows recorded/projected state, phase/day information, moon and Hijri date, symptoms/plans, and contextual actions. **Full day details** opens the retained `DayDetailSheet` for the richer day view; its phase guidance uses the shared `ActionCards` component rather than a second implementation.
- Day actions:
  - Recorded period: **Move date** through the shared date sheet; **Remove** through a confirmation dialog.
  - Non-future unrecorded day: **Period started here**.
  - Non-future day: **Symptom** editor.
  - Any day: **Plan** reminder editor.
- Future days show planned reminders; past days show reported symptoms/plans without duplicate empty messages.

`DayDetailSheet` remains available through **Full day details** in the inline panel. The inline panel stays the quick view; the sheet is an explicit, optional deeper view rather than a duplicate automatically opened flow.

### Insights — `lib/screens/insights/insights_screen.dart`

The current Insights tab is one consolidated, pull-to-refresh screen:

- Average cycle, sample standard deviation/regularity label, and forecast score.
- Cycle-length chart with mean, spread band, and an explanation disclosure.
- Current estimate card, recorded-start count, estimator rows, method/uncertainty disclosure, or a paused-forecast state.
- Heat-index history chart with phase bands or a climate-empty state.

The consolidated summary cards link to three retained standalone detail pages:

- **Open detailed cycle length** → `CycleLengthPage` (`cycle_length_page.dart`)
- **Open prediction method** → `PredictionPage` (`prediction_page.dart`)
- **Open heat and cycle details** → `HeatCyclePage` (`heat_cycle_page.dart`)

The summary remains the default view; these are explicit detail navigations, not duplicate charts rendered inline.

### Settings — `lib/screens/settings/settings_screen.dart`

A dismissible **Stays on this phone** summary card is followed by three groups:

- **Her cycle:** Cycle mode, Preferences, Symptoms, Care reminders.
- **The app:** Notifications, Location, Appearance, Health information.
- **Data:** Privacy and data, About.

Each row pushes the corresponding screen listed in the next section. Dismissing the summary card is persisted.

## 3. Pushed screen inventory

| Screen | Entry point(s) | Route / shell | Purpose and states |
| --- | --- | --- | --- |
| `PartnerGuideScreen` | Today ways/avoid/guide links, onboarding, quiet Today, insufficient history | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Four phase cards with do/skip lists and food ideas. A known current phase is moved first and marked as the estimate. |
| `PartnerTopicsScreen` | Ways sheet and Today **More for you** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Ground rules, four kinds of day, contraception, bleeding/bathing, loss, postpartum and other topic cards. `initialKey` moves that topic to the front; every topic remains shown. |
| `NotesPage` | Today **Notes** peek | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Recent day notes plus links to full symptom history and care reminders. |
| `WeatherPage` | Today **Weather** peek | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Current climate strip, fallback/empty states, explanation, and a link to Location. |
| `CalendarsPage` | Today **Moon** peek | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Astronomical moon, computed Hijri date, Nakshatra, and explanations that these do not alter the cycle estimate. |
| `LocationPage` | Settings **Location**; Weather page **Location** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Division/district dropdowns, manual latitude/longitude, validation, **Use Dhaka**, save status and snackbars. |
| `CycleModePage` | Settings **Cycle mode** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Predicting, hormonal contraception, or paused. Paused mode exposes pregnancy, loss, postpartum, and other reasons. |
| `PreferencesScreen` | Settings **Preferences** | Named `preferences`; `elaraRoute`; `ElaraScreen(back: true)` | **What she has said** and **What you have noticed**, with private/shared and confirmed/unconfirmed provenance. Rows open the preference editor sheet. |
| `SymptomsScreen` | Settings **Symptoms**; Notes page history row | Named `symptoms`; `elaraRoute`; plain `Scaffold` | Recent symptoms grouped by day, summary/empty state, **Record**, and row-to-editor editing. |
| `RemindersScreen` | Settings **Care reminders**; Notes page history row | Named `reminders`; `elaraRoute`; plain `Scaffold` | **Past**, **Coming up**, and **Done** sections; pending count; completion checkbox; **Plan** and edit actions. |
| `NotificationsPage` | Settings **Notifications** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Master switch plus daily briefing, PMS warning, ovulation window, period start, and climate spike switches. Master-on asks for an in-app rationale before Android permission. |
| `AppearancePage` | Settings **Appearance** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | System/Light/Dark choice and light/dark palette previews. |
| `MedicalScreen` | Settings **Health information** | Named `medical`; `elaraRoute`; plain `Scaffold` | General medical disclaimer, topic index, and source list. The topic disclosure chevron opens a topic. |
| `MedicalTopicScreen` | Medical topic chevron | Named `medical/{topic.id}`; `elaraRoute`; plain `Scaffold` | Summary, urgent note when present, educational sections, when-to-seek-help flags, and source links. |
| `PrivacyPage` | Settings **Privacy and data** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Consent status and withdrawal, data-use/privacy explanation, notification-detail privacy toggle, encrypted export, restore, and deletion. |
| `AboutPage` | Settings **About** | Unnamed `MaterialPageRoute`; `ElaraSubPage` | Version/build, licence, developer, engine/typefaces, medical limitation, external links, automatic update setting, and manual update result sheet. |

### Back-control observations

These are source-derived findings to verify on a device, not newly executed UI test results:

- `ElaraSubPage` pages have an always-visible floating **Back** button.
- `PreferencesScreen` uses `ElaraScreen(back: true)`, but that button fades in with the compact bar after scrolling; it is hidden and non-interactive at rest.
- `SymptomsScreen`, `RemindersScreen`, `MedicalScreen`, and `MedicalTopicScreen` use plain `Scaffold`s and contain **no in-page Back control**. Their return path depends on system navigation rather than a visible app button.
- The root’s left-edge handler is not evidence that edge-back works on pushed routes; no pushed-page edge-swipe test was found.

## 4. Dialogs, bottom sheets, and editors

| Surface | Opened from | Contents / behaviour |
| --- | --- | --- |
| **Log chooser** bottom sheet | Centre + on every root tab/rail | **A period start** → shared date sheet; **A symptom** → symptom editor. |
| `ElaraDateSheet` | Period-start logging, Calendar move-date, symptom date, reminder date, and the retained legacy day sheet | Inline month grid, typed date, quick chips where supplied, earliest/latest bounds, and immediate day-tap selection. Onboarding uses its own inline calendar instead. |
| `SymptomEditor` bottom sheet | Global Log, Today notes, Calendar day panel, Symptoms list, retained day sheet | Date, symptom kind, 1–3 severity wording, optional 140-character note; save, edit, remove, and **Not now**. |
| `CareReminderEditor` bottom sheet | Today notes, Calendar day panel, Reminders list, retained day sheet | Date from 60 days back to one year ahead, title, quick title chips, optional 140-character note, done flag when editing; add/save, remove, and **Cancel**. |
| Preference editor bottom sheet | Preferences rows and add actions | Category, 120-character value, share/private for her answers or confirmed/unconfirmed for observations; save, delete, and cancel. |
| **How sure is this?** sheet | Today hero info button | What the estimate rests on and its uncertainty; scroll-controlled and capped to the viewport. |
| Ways sheet | Ways row see-all action | Full suggestion list rendered by the retained `CareSuggestions`/`CareCard` components, general guidance, and a route to the phase guide. |
| Update result sheet | About → check for updates | Current/newer/offline/server-error states, release notes/file sizes where available, and release-link action. |
| Remove-period dialog | Calendar day actions; retained day sheet | Names the actual period start and requires confirmation before deletion. |
| Legacy-delete dialog | Consent upgrade screen | Cancels pending notifications/background rescheduling, then deletes recorded periods after confirmation through `ConsentProvider.revoke()`. |
| Notification permission rationale | Notifications master switch on | **Not now** leaves the switch off; **Continue** requests Android permission. Denial produces guidance to use system settings. |
| Export dialog | Privacy and data | Passphrase + confirmation; creates an encrypted backup and opens the share flow. |
| Restore dialog | Privacy and data | Paste backup contents and passphrase, decrypt/preview, then explicitly replace history if requested. |
| Withdraw-consent dialog | Privacy and data | Requires typing **withdraw** before deleting data and clearing reminders. |

Location division/district dropdowns and external browser/share sheets are platform surfaces rather than additional Flutter pages.

## 5. Data, services, and background entry points

| Area | Implementation |
| --- | --- |
| Local database | Sqflite `elara.db`, schema v5. Tables: `cycles`, `climate_cache`, `settings`, `consent_records`, `preferences`, `symptoms`, and `care_reminders`. Migrations and downgrade refusal are covered by tests. |
| Prediction | `PredictionProvider` is derived from cycle/settings revisions. `PredictionService` computes locally from recorded history; resume and calendar-day changes trigger refresh. |
| Climate | Open-Meteo/Open-AQ lookups for the saved coordinates, cached snapshots, seasonal fallback, and fallback provenance. This is the app’s forecast/air-quality network path. |
| Care recommendations | Combines private/shared preference provenance, reported symptoms, climate, and written guidance. Private answers are not used as shared evidence. |
| Notifications | Five local-notification types; exact alarms when allowed and inexact fallback otherwise; daily background rescheduling and reboot receivers. Notification previews default to redacted text unless the privacy setting is enabled. |
| Notification taps | `NotificationService` handles foreground responses and cold-launch details. `NotificationRouter` maps `briefing`, `pms`, `ovulation`, and `climate` payloads to Today, and `period` to Calendar with its payload date. Requests are consumed once by the root tabs; malformed/unknown payloads are ignored. Device delivery still needs validation. |
| Exact-alarm helper | `requestExactAlarmPermission()` exists but has no caller in the current source; scheduling itself chooses exact versus inexact mode. |
| Updates | Manual check from About and optional startup checks throttled to six hours. |
| Backup | Passphrase-protected PBKDF2/AES-256-GCM export of cycle history, restore preview/replacement, and user-selected sharing. |
| External links | About links and medical sources open externally through `url_launcher`, with clipboard/snackbar fallback where opening fails. |
| Debug verification | Debug-only Android intent extra `elara_verification=showTestNotification` and Dart channel `elara/verification`. This is test tooling, not a release deep link. |

## 6. Responsive, layout, and visual states

### Window and navigation states

| Condition | Behaviour |
| --- | --- |
| Width `<600` | Compact layout bucket. |
| Width `600–899` | Medium layout bucket. |
| Width `≥900` | Expanded layout bucket. |
| Width `≥720` **and** height `≥520` | Side rail; no floating bottom bar. |
| Otherwise | Floating bottom bar, including wide-but-short windows. |
| Height `<520` | Short layout: 60 dp bottom bar, 48 dp centre action, edge-to-edge bar treatment. Normal bar/action are 76/56 dp. |
| Horizontal drag on the root `PageView` | Changes root tabs; vertical drags remain scrolling. |

### Content and cards

- General readable column: **560 dp**. Some standalone cards use narrower caps.
- Gutters scale on compact windows and are clamped; medium/expanded gutters are larger.
- Horizontal row allowance: viewport width on compact, **720 dp** medium, **840 dp** expanded.
- Row cards use an 0.84 ratio with **240–420 dp** bounds, so wide screens show multiple cards rather than one stretched card.
- The recent full-bleed repair uses `OverflowBox` so selected cards remain inside rail/page insets. Screenshot geometry assertions cover the first card and its alignment at nine window sizes.
- Titles use 40 dp display type, reducing to 32 dp for long titles; compact bars appear on scroll. Today and the shared `ElaraScreen` use different scroll-offset ramps.

### Theme, motion, and content states

- System, light, and dark themes; phase-aware accent colours are derived from the current prediction.
- Reduced motion removes route/control animation durations; system-bar styling is shared across regions.
- Today has loading, onboarding, insufficient-history, populated, overdue/confirm, late, paused, contraception, pregnancy, loss, and postpartum states.
- Calendar distinguishes recorded/projected/future days and no-timeline states; its detail is inline rather than modal.
- Editors use scroll-controlled sheets with viewport caps and keyboard bottom insets.

The screenshot harness’s nine explicit window shapes are:

`320×568`, `360×640`, `360×800`, `412×915`, `428×926`, `768×1024`, `800×1280`, `1024×768`, and `873×470`.

## 7. Validation coverage and remaining gaps

### Existing automated coverage

| Area | Coverage present in `test/` |
| --- | --- |
| Data/providers | Schema/migrations, consent and revocation, cycle corrections/date edges, cycle modes, settings, preferences, symptoms, reminders, entry coverage. |
| Services | Prediction/calendar behaviour, care recommendations, climate/fallbacks, backup cryptography/restore, notification briefing/privacy/icon resources, update service. |
| Root/navigation | Four-tab tap navigation, horizontal swipes, centre Log flow, rail/bottom-bar selection, shell observer with dialogs/sheets/pages, and parallax. |
| Responsive layouts | Phone widths 320/360/375/390/430, 320×640, 720 dp rail, boundaries 599/600/899/900/1280, landscape 844×390, and foldable-width 673×841. |
| Text/layout sweeps | Four root tabs at 1.0/1.3/1.5/2.0× text; Symptoms, Reminders, Medical index/topic at 320/390 dp and 1.0/1.3/1.5/2.0×; consent and retained day sheet at additional sizes; selected cards/climate/About/quiet Today have their own scale checks. |
| Screen flows | Today variants, period-confirm gating, Calendar and date correction, Insights charts, settings sections, medical content/topics, preferences provenance/editing, symptom/reminder editing, and Today subpages. |
| Accessibility/theme/motion | Calendar semantics, reduced-motion behaviour, press feedback, icon vocabulary, phase theming/OKLab, edge-to-edge and system-overlay stability. |

### Existing run evidence

- General CI run **51323541659**, Date zones run **51323541610**, Screenshots run **51323541854**, and Android CI run **51323541642** completed successfully for source `50ada73`.
- Screenshot artifact `17659620138` is extracted at `/home/user/elara-50ada73-render/`; its log is `/home/user/elara-50ada73-render.log`. The render recorded all **13 GEOMETRY** cases, **42 phone renders**, and **18 other-window renders**. The new first-card assertions passed at all nine sizes.
- Android artifacts and emulator logs are under `/home/user/elara-50ada73-android/`. The debug APK built and API **29/33/35** emulator jobs completed; their logs report no app crash/ANR.
- HEAD `0302139` is a docs-image-only commit after those runs, so these are evidence for the same app source, not a fresh full-suite run on the documentation commit.
- Repeated local full-test/analyze/render attempts and a focused tablet-row test timed out. **No local full-suite pass is claimed.**

### Gaps that still need action or verification

1. **Android harness evidence is not flow sign-off.** On every API 29/33/35 run, the harness could not find the expected consent button and all four tab nodes. Every `notification-icon-check.txt` says `NOTIFICATION_ICON_CHECK=not-found`, and the status-bar dump did not find the Elara notification. Green job status therefore does not prove consent, tab navigation, or notification delivery/icon behaviour on those devices.
2. **The text/layout matrix is not uniform across the whole app.** It does not give every reachable route, every bottom sheet/editor, keyboard-open states, or rail-plus-pushed-route combinations the same width/text-scale coverage.
3. **Return navigation needs a focused check.** Four pushed screens lack an in-page Back control; Preferences’ Back appears only after scrolling. Pushed-page edge-back and system-back behaviour were not established by the device evidence.
4. **Notification tap routing and cleanup are not fully mapped.** Payloads exist, but no response-to-screen router was found. Tap destination, redacted versus detailed previews, exact-alarm fallback, reboot rescheduling, and status-bar icon rendering still need device verification. Also verify the legacy consent gate’s **Delete the records instead** path: it calls `ConsentProvider.revoke()` directly, unlike Settings, which explicitly calls `cancelEverything()` first.
5. **Retained legacy UI needs a decision.** `CycleLengthPage`, `PredictionPage`, `HeatCyclePage`, `DayDetailSheet`, `ActionCards`, and `CareSuggestions`/`CareCard` have no current production call site. Some remain test/tool inputs. Remove, rewire, or explicitly document them rather than treating them as active screens.
6. **A latent shared-widget defect remains outside current screens.** `ProtoSegmented` contains `options.length.clamp(1, 1)`, forcing the pill divisor to 1. Only test/tool callers were found, so this is not currently a demonstrated production-screen failure; fix it before reusing the widget.

## 8. Source map for further work

- App/bootstrap/providers: `lib/main.dart`, `lib/providers/`, `lib/data/database_helper.dart`
- Root/navigation/shells: `lib/screens/root_scaffold.dart`, `lib/widgets/elara_screen.dart`, `lib/widgets/sub_page.dart`, `lib/widgets/elara_route.dart`, `lib/widgets/shell_observer.dart`
- Today: `lib/screens/today/`
- Calendar: `lib/screens/calendar/`
- Insights: `lib/screens/insights/`
- Settings/privacy/notifications/location: `lib/screens/settings/`
- Care/medical: `lib/screens/care/`, `lib/screens/medical/`
- Preferences/symptoms/reminders: `lib/screens/preferences/`, `lib/screens/symptoms/`, `lib/screens/reminders/`
- Shared editors/date UI: `lib/widgets/date_sheet.dart`, `lib/widgets/prototype_ui.dart`
- Background/services: `lib/services/`, `android/app/src/main/`
- Tests: `test/providers/`, `test/screens/`, `test/widgets/`, `test/services/`, `test/data/`, `test/theme/`, `test/utils/`, `test/content/`
- Render/device harnesses: `tool/screenshots/`, `tool/android_ui/`
