# QA scenario plan

One person wears every hat here, so QA runs as a written plan with named
owners (see `TEAM_ROLES.md`). This is the scenario matrix: what a user can
actually do to this app, what happens, and where each answer is pinned.
"Automated" means a suite in this repository fails when the answer changes.
"Device session" means a human pass on real hardware is queued.

Last recorded pass: 2026-12-21; device-session items remain queued.

## 1. Dates and time (the highest-risk surface)

| Scenario | Expected | Where it is pinned |
| --- | --- | --- |
| A period start in 2000 | Recorded, kept as its own date | `test/providers/edge_date_scenarios_test.dart` |
| A gap of decades between starts | Kept as one honest interval; no crash | same |
| A start on Feb 29 | Survives storage and reads back as itself | same |
| Dec 31 → Jan 1 starts | Count as one day apart; refused as the same period | same |
| A start in the future (tomorrow, next year) | Refused: "A period cannot start in the future." | same |
| Today as a start | Accepted (today is the last acceptable day) | same |
| Open Today across local midnight | The provider refreshes cycle day 1 → 2; the shell ticker checks every minute and cancels on disposal | `test/providers/providers_test.dart`, `test/widgets/calendar_day_ticker_test.dart`; provider files also run in the four-zone CI matrix |
| Two starts one day apart | Refused as the same period, with the earlier date named | same |
| Ten days apart | The first accepted gap | same |
| Duration 0 | Refused | same |
| The same date entered twice | One entry; the second updates the first | same |
| Confirming a date in the date sheet ("Which day did it started?") | The **database row** moves | `test/screens/move_date_test.dart`, light and dark |
| 02:00 in Dhaka, the day the date flips | The phase classifies the wall-clock day | `test/services/prediction_calendar_test.dart`, ×5 zones |
| A 23-hour or 25-hour day (DST) | Counts as one calendar day | `test/data/date_keys_test.dart` |
| Pacific/Chatham (+12:45) | Gap counters and labels agree with the record | `.github/workflows/date-zones.yml` runs the calendar suite in 4 zones on every push |
| Text says "yesterday"/"tomorrow" across a DST change | Labels hold | `test/widgets/` label sites use `addCalendarDays` |

## 2. Recording and editing

| Scenario | Expected | Where |
| --- | --- | --- |
| Log symptoms from a tab with no logging control | The sheet opens anyway | `test/widgets/responsive_test.dart` › centre action |
| Move a recorded start | The row moves; calendar and countdown follow | `test/screens/move_date_test.dart` |
| Remove a recorded start | Gone from the row level; the period covering day 3 finds it too | `test/providers/entry_covering_test.dart` |
| Duplicate and out-of-order rows in storage | Tolerated; prediction stable across repeated calls | `test/services/prediction_service_test.dart` › robustness |
| Preferences and symptom sheets: add / edit / share / delete | Full gesture path | **Device session** (the widgets are tested; the gesture path is not) |

## 3. States and modes

All nine hand-written states (four phases plus five non-predicting modes) have
help and avoid copy; predicting uses the phase-specific set. The
contraception/loss/pregnancy/pause states say the things they exist for:
`test/widgets/ways_to_avoid_test.dart`, `test/content/claims_test.dart`.

| Scenario | Expected | Where |
| --- | --- | --- |
| Switch to hormonal contraception mid-history | Forecasting rests with the reason on the home screen | `test/widgets/` mode screens |
| Pregnancy / after a loss / after a birth | No invented countdowns | screens tests + the screenshots render them |
| "Rather not say" from day one | Useful without any data | `today-paused-*` renders + widget tests |

## 4. Permissions and system behaviour

| Scenario | Expected | Where |
| --- | --- | --- |
| Open the app, never touch notifications | No permission prompt, ever | `test/widgets/notifications_permission_test.dart` |
| Turn reminders on | Rationale first; Android asks only after "Continue" | same |
| Deny the system prompt | The intent survives; the app names the way back | same |
| Withdraw consent | Every schedule cancelled **before** the data dies | `test/widgets/privacy_data_section_test.dart` |
| Theme change / keyboard / rotation | The status and navigation bars keep one style, no strobe | `test/widgets/system_ui_stability_test.dart` |
| App resumed from background | Reminders reschedule; no permission ask | `main.dart` `_refreshSchedule` contract |
| Flickering bars + app exiting after seconds on mid-range phones | Bar style has one writer; the exit report still needs device confirmation | Bar style: `test/widgets/system_ui_stability_test.dart`. Exit: **Device session** — install on a Redmi-class phone, leave the app open through a keyboard open/close, theme flip and one screen rotation |
| Boot completed broadcast | Scheduled reminders survive reboot | **Device session** (the receiver is registered; the alarm firing is not automatable here) |

## 5. Backup, restore and data lifecycle

| Scenario | Expected | Where |
| --- | --- | --- |
| Export with a passphrase | AES-GCM envelope; iterations 210 000 | `test/services/backup_service_test.dart` |
| Restore a forged 1 000 000 000-round file | Refused at parse, in bounded time | same |
| Restore a truncated or wrong-shaped file | "This backup is damaged" | same |
| Restore over existing data | The consent log survives the schema upgrade without duplicating a cycle | `test/data/consent_schema_test.dart` |
| The database on disk from version 4 | Migrates to version 5; old rows keep their meaning | `test/data/database_helper_test.dart` |
| Delete everything | One control; empty afterwards | `test/widgets/privacy_data_section_test.dart` |

## 6. Devices and layouts

The window-size matrix (320→1280 dp, 200% text, landscape, foldable width,
breakpoint boundaries) runs as widget tests:
`test/widgets/responsive_test.dart`, `text_scale_sweep_test.dart`,
`s12_text_scale_test.dart`. The compiled app is photographed at ten windows
by the Screenshots workflow (`docs/screenshots-device` artifact).

| Scenario | Expected | Where |
| --- | --- | --- |
| Every tab at 320 dp wide | No overflow | `responsive_test.dart` › small screen |
| 200% text | Every tab survives; calendar cells grow | `responsive_test.dart`, `s12_text_scale_test.dart` |
| Landscape phone (short height) | Nav compacts; the read stays | `responsive_test.dart` › shapes |
| Unfolded foldable width (673 dp) | Lays out as its own size class | same |
| The hero at 320×640 | A normal vertical scroll reveals the whole countdown above the navigation fade and capsule; the initial capture may still place it behind the bar | `test/widgets/responsive_test.dart` › `the countdown scrolls clear of the navigation bar`; refreshed device capture and physical Redmi session remain queued |
| Scrolled Today with the compact title | The title stays readable and the guidance captures have a clean top edge | `tool/screenshots/screenshots_test.dart` measures the heading frame; inspect the refreshed light and dark renders |
| Landing page phones and small-screen navigation | Pinned light/dark variants stay pinned, AUTO follows the root theme, captures are not cropped, and anchored content clears the fixed header | `web/src/components/Phone.tsx`, `web/src/index.css`; local Playwright at 320, 390 and 1440px plus `npm run build`. Direct external preview fetch still requires the sandbox traffic-access token |
| Landing page after a screenshot refresh | The site builds with the refreshed PNGs | `pages.yml` runs after a successful Screenshots run on main; inspect the Pages deployment |

## 7. Network and services

| Scenario | Expected | Where |
| --- | --- | --- |
| Update check during an outage | The last answer is served, labelled "checked earlier" | `test/services/update_service_test.dart` |
| Update check rate-limited (429) | Same | same |
| No cache and no network | "Could not check", not a stale claim | same |
| Weather fetch fails | Partial snapshot keeps its "estimated" marker in the cache | `test/services/climate_service_test.dart` |
| Weather with no district picked | The row says so, without inventing numbers | widget tests |

## 8. Voice and content

| Scenario | Expected | Where |
| --- | --- | --- |
| Any screen copy | No promise the engine cannot deliver; no em dashes; the house voice | `test/content/claims_test.dart`, `voice_test.dart` |
| Bangla strings | Shaped conjuncts, not Latin fallback | `tool/fonts/build_hind_siliguri.py --check` in CI |
| Medical cards | Each names its publisher; contraception/diagnosis points to a clinician | `test/content/` |

## How to run a pass

Follow `docs/TESTING_POLICY.md`: targeted suites locally (2 GB sandbox),
everything in CI. New scenarios join this table with their pin in the same
change that fixes them.
