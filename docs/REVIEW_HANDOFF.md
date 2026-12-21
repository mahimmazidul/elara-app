# Agent handoff: Elara code review

- **Repository:** [mahimmazidul/elara-app](https://github.com/mahimmazidul/elara-app)
- **Repository owner:** `@mahimmazidul` (public GitHub handle)
- **Review base:** `da7b54e` (`main`, audit snapshot from 2026-12-10)
- **Review state:** findings only; no app behavior fixes are included.

## Resolution: 2026-12-21 hardening pass

Every finding in the register below has been **fixed and regression-tested**
on `main`. The findings are kept as written for the record. The summary:

| # | Finding | Fixed in | Regression test |
| --- | --- | --- | --- |
| 1 | P1 · Consent withdrawal left reminders scheduled | `fix(notifications)` — withdrawal cancels everything first (`cancelEverything`), reschedules nothing after; call order asserted | `privacy_data_section_test` › withdrawal-order contract |
| 2 | P2 · Prediction classified yesterday in the early morning (+offset zones) | `fix(dates)` — the requested day crosses the isolate boundary as a whole calendar day (`utcCalendarDay`), both paths | `prediction_calendar_test` › 02:00 and 21:00 wall-clock cases (production `compute()` path) |
| 3 | P2 · Partial climate fallbacks lost their "estimated" marker in cache | `fix(climate)` — schema v5 persists `is_fallback`/`season_note`, with a migration that keeps old rows' old meaning | `climate_service_test` › partial-fallback reload; `database_helper_test` › provenance round-trip + real v4→v5 file migration |
| 4 | P2 · Committed lockfile did not resolve under the pinned toolchain | `fix(dates)` — `pubspec.lock` regenerated under 3.47.9; `flutter pub get --enforce-lockfile` passes | CI `Resolve dependencies` + the committed lock |
| 5 | P2 · `daysBetween` wrong across DST transitions | `fix(dates)` — days counted as UTC ordinals | `date_keys_test` › 23-hour and 25-hour days count as 1 |
| 6 | P2 · Backup accepted an unbounded PBKDF2 workload | `fix(hardening)` — `maxPbkdf2Iterations` bound + field-shape checks at parse | `backup_service_test` › billion-round refusal in parse time |
| 7 | P2 · Notification permission requested without opt-in | `fix(notifications)` — ask only at explicit "Enable notifications", after in-app rationale; denial keeps intent and names the way back | `notifications_permission_test` › 4 cases (ask-after-consent, denial, grant, teardown) |
| 8 | P3 · Database open did not await the default-settings batch | `fix(climate)` — awaited | covered by the cold-start schema tests |
| 9 | P3 · Update checker discarded its stale cache when offline | `fix(hardening)` — stale cache served on outage/rate-limit, marked `isStale`, labelled "checked earlier" in the UI | `update_service_test` › stale fallback ×2 + no-cache failure + provider summary |
| 10 | P2 hardening · Declared SDK floor below the patched floor | `fix(hardening)` — floors raised to Dart 3.13.7 / Flutter 3.47.8 | `tool/check_workflows.py` keeps every workflow on the pin |

**Also changed beyond the register (owner's multi-device directive):**

- The register's #2 was the tip of a deeper defect class: engine calendar
  dates (UTC midnights) were read as instants by the shared date helpers,
  so `daysUntilNextPeriod` could disagree with the rendered date in every
  non-UTC zone. `ElaraResult` now normalizes every date it hands the UI.
- New CI workflow `date-zones.yml` runs the calendar suite under
  `TZ=UTC`, `Asia/Dhaka`, `America/New_York` and `Pacific/Chatham` — the
  zones where these bugs lived — on every push. UTC-only CI was the reason
  the register existed.

**Verification run in this pass:** targeted suites green locally under the
pinned 3.47.9 toolchain (dates ×5 zones, prediction incl. the production
isolate path, notifications, privacy/withdrawal, database + migration,
climate, backup, update, about/settings ripple checks); `dart analyze` on
every touched file; `tool/check_workflows.py`, `tool/check_manifest.py`,
`tool/check_pins.py` green. Full suite + Android emulator matrix run in
GitHub Actions after push, per `docs/TESTING_POLICY.md`.

---

## Instructions for the next agent

Please read this review before changing code. Address the findings in priority order, add/retain focused regression tests, and update this handoff with what was fixed and what verification ran. Do not treat this document as permission to change or delete user data. Verify the Android permission, notification, and calendar-date behavior on the relevant Android/timezone paths.

---

# Elara repository review

**Reviewed checkout:** `main` at `da7b54e` (`2026-12-10`). Origin has since advanced to `106ee9a` (28 additional commits since `58606fc`), including changes to date handling, consent, calendar/onboarding screens, and tests. Several findings—especially DST day counting and consent withdrawal—may have changed. Treat this list as a historical audit snapshot and revalidate every finding and line reference against current `main` before acting.
**Scope:** broad static and targeted review of the Flutter/Dart app, SQLite schema and migrations, prediction/climate/backup/notification/update services, tests, Android configuration, CI checks, and project handoff docs. **No application files were changed.**

## Coverage follow-up (current worktree)

- Added two widget tests in `test/widgets/responsive_test.dart`: selecting each of the four visible bottom-navigation destinations updates its selected semantics, and the floating Log action opens the symptom editor, allows symptom selection, and dismisses it with “Not now”.
- Existing coverage also exercises several other app controls and flows, but there is **not yet exhaustive function coverage for every visible button throughout the app**. Continue from a per-screen/button inventory and add test-only coverage; do not change app behavior.
- An earlier draft test tapped “Record” in the UI but observed an empty provider list; that UI-to-database save path remains unverified here (the provider persistence tests pass), so the widget test covers opening, selecting, and cancelling rather than asserting a saved record.
- CI on commit `35aff2e` passed static analysis and all four test shards; Android CI also passed the APK build and emulator checks for API 29, 33 and 35. CI exposed two test issues that were fixed before the green run: a deprecated semantics API and a label finder that stopped matching after the upstream navigation semantics changed.
- The full `responsive_test.dart` suite did not complete reliably in this sandbox under the 2 GB memory limit; follow `docs/TESTING_POLICY.md` and use CI for the full suite rather than repeating it locally. The findings remain an audit snapshot from `da7b54e`, not a fresh review of the current source.

## Findings

### 1. [P1] Consent withdrawal can leave health-related reminders scheduled

**Where:** `lib/screens/settings/privacy_data_section.dart:362–387`; `lib/providers/consent_provider.dart:98–114`; `lib/services/notification_service.dart:182–195, 506–558`.

The withdrawal flow calls `rescheduler.reschedule()` *before* `consent.revoke()`. That refresh can cancel and then recreate upcoming notifications from the still-present cycle history. `revoke()` then clears SQLite, but it does not cancel Android's already-queued notifications or the periodic alarm. The confirmation text promises that the schedule is cleared, so the implementation and user promise disagree. Notifications may still appear after withdrawal; the background alarm can also remain registered.

**Suggested fix:** expose an explicit cancellation operation, cancel pending app notifications and the periodic alarm as part of withdrawal, then clear local data. Add a regression test that verifies both cancellation and the post-withdrawal state; do not treat “reschedule” as “clear schedule.”

### 2. [P2] Prediction classification can use yesterday's date in the early morning in Bangladesh

**Where:** `lib/services/prediction_service.dart:181, 378–390`.

Cycle records are normalized to UTC calendar dates before they are serialized, but the requested date is sent as `now.millisecondsSinceEpoch` and reconstructed as UTC at line 181. For a local time before the UTC offset, the reconstructed UTC date is the prior calendar date. I reproduced this with `TZ=Asia/Dhaka`: a prediction at `2026-04-10 02:00` with a period start recorded on April 10 returned no phase, while the same case at 09:00 classified normally. This can affect the phase/day shown and background predictions run around 03:00 local time. Existing tests use 09:00 or run in UTC, so they miss the boundary.

**Suggested fix:** serialize the requested *calendar date* explicitly (year/month/day or the engine's UTC `calendarDate` representation), not a local instant. Add a test in a positive-offset timezone for midnight-to-offset-hour dates and a period starting “today.”

### 3. [P2] Partial climate fallbacks lose their “estimated” marker in the cache

**Where:** `lib/services/climate_service.dart:42–70`; `lib/data/database_helper.dart:161–171`; `lib/data/models/climate_snapshot.dart:166–182`.

If one source succeeds and the other fails, `getTodayClimate` creates a snapshot with `isFallback: true` and a `seasonNote`, then writes it to SQLite. The `climate_cache` schema and `toMap` do not store either field; `fromMap` therefore reconstructs the cached row with the default `isFallback: false` and no season note. For up to the three-hour cache TTL, the app can present seasonal PM2.5 or weather estimates as live measurements after a reload.

The all-sources-down fallback is returned without being cached, so the defect is specifically the **partial** fallback case. Current tests assert the returned object but not the cached object.

**Suggested fix:** persist provenance (with a migration), or do not cache partial estimates as live snapshots. Add a test that reloads a partially estimated row from the database and verifies its provenance remains visible.

### 4. [P2] Committed dependency lock does not resolve under the pinned toolchain

**Where:** `pubspec.lock` (`test_api` 0.7.14); `.github/workflows/ci.yml` pins Flutter 3.47.9.

With Flutter 3.47.9 / Dart 3.13.7, `flutter pub get --enforce-lockfile` exits 65. A normal `flutter pub get` changes two dependencies: downgrades `test_api` from 0.7.14 to 0.7.12 and removes `listen` 1.0.1. This means the checked-in lockfile is not the dependency solution used by the pinned CI toolchain; normal CI silently resolves a different graph.

**Suggested fix:** regenerate and commit `pubspec.lock` with the exact pinned Flutter version, then verify `flutter pub get --enforce-lockfile` succeeds. No lockfile changes were retained from this review.

### 5. [P2] Calendar-day differences are wrong across daylight-saving transitions

**Where:** `lib/data/date_keys.dart:16–22`.

`daysBetween` subtracts local midnights and floors elapsed hours with `.inDays`. A calendar day containing a DST change is not always 24 hours. I reproduced `2026-03-08` → `2026-03-09` in `America/New_York`: the difference is 23 hours and `daysBetween` returns **0**, not 1. This affects cycle lengths, countdowns, and other calculations for users/devices in DST time zones.

**Suggested fix:** compare UTC calendar-date ordinals (or construct UTC midnight from each local date's year/month/day) and add spring-forward and fall-back tests.

### 6. [P2] A pasted backup can request an unbounded PBKDF2 workload

**Where:** `lib/services/backup_service.dart:204–219`.

The envelope accepts any integer `iterations >= 10,000` and passes it to PBKDF2 before it can authenticate the backup. A crafted file can set an enormous iteration count and force unbounded CPU work during restore. The passphrase is not needed to trigger the expensive derivation.

**Suggested fix:** enforce a documented upper bound before deriving the key; also validate the declared KDF/cipher identifiers and expected salt, nonce, and MAC lengths. Add a test that rejects an excessive iteration count quickly.

### 7. [P2] Notification permission is requested without the user's notification opt-in

**Where:** `lib/main.dart:145–158`; `lib/screens/settings/notifications_page.dart:20–25, 37–79`.

The app requests Android notification permission on the first post-frame callback and every resume, without first checking the in-app master switch or waiting for the user to enable notifications. Conversely, the in-app “Enable notifications” toggle only calls the rescheduler; it does not request permission at the moment of user intent. This can prompt on first launch (while the consent gate is appearing) and does not give a clear retry path after denial.

**Suggested fix:** request permission only from an explicit enable action, explain why before the OS prompt, respect the master switch on resume, and test granted/denied/revoked states on Android 13+.

### 8. [P3] Database creation does not await the default-settings batch

**Where:** `lib/data/database_helper.dart:72–86`.

The schema batch is awaited, but `batch2.commit(noResult: true)` for initial settings is not. The database-open callback can return before this write completes, and any commit failure is unobserved. SQLite's serialized queue may mask the timing in normal reads, but the write should still be awaited so open completion and failures are reliable.

**Suggested fix:** `await batch2.commit(noResult: true);` and keep a cold-start test that checks the default rows are present immediately after open.

### 9. [P3] Update checker does not serve its stale cached answer when offline

**Where:** `lib/services/update_service.dart:251–277, 313–324`.

When a cache exists but is past its freshness window, the service correctly tries a conditional request. If that request times out, is rate-limited, or fails, it returns `UpdateFailed` instead of interpreting the stale cached body. Thus the persisted cache helps rate-limit usage while online, but offers no last-known release information during an outage.

**Suggested fix:** when a stale cache exists, return its parsed result with an explicit stale/offline marker or a quiet status; do not present it as freshly checked.

### 10. [P2 hardening] Declared SDK floor is lower than the required patched floor

**Where:** `pubspec.yaml:6–8`; `pubspec.lock:798–800`.

The project declares Dart `>=3.10.0` and Flutter `>=3.47.0`, while the loaded Flutter guidance requires Dart `>=3.13.7` and Flutter `>=3.47.8` for the cited TLS security fix. CI is pinned to Flutter 3.47.9 / Dart 3.13.7, so the current CI build uses the patched SDK; however, the manifest still permits developers or downstream builds to use older versions.

**Suggested fix:** raise the declared lower bounds to the patched floor (and keep the pinned CI version at or above it).

## Non-blocking conformance and maintenance notes

- **State/navigation/structure:** the repository uses `ChangeNotifier` + Provider, imperative Navigator routes, and top-level `data/`, `providers/`, and `screens/` directories. That differs from the requested skill set's BLoC, GoRouter, and feature-first examples. I have **not** proposed a broad migration during an audit; if those are mandatory project requirements rather than reference patterns, handle that as a deliberate architecture migration with a separate decision and tests.
- **Project docs are out of date:** `docs/DEVELOPMENT_PROGRESS.md` still records remote head `39341fd`, CI pending, and target SDK 34, while the audit checkout was `da7b54e` (the repository has since advanced to `58606fc`) and Android Gradle sets target SDK 36. It also gives a different test count from current CI docs. `AUDIT.md` is based on `7548c05` and still describes missing consent/export functionality that now exists. The 2026-12-09 handoff status board says several items are “not started” and cites an older commit. These files should be reconciled before being used as current project state.
- **README/testing-policy conflict:** `README.md` suggests running the whole suite with `flutter test`, while `docs/TESTING_POLICY.md` says not to run the full suite in this 2 GB sandbox and to leave it to CI. Prefer the explicit testing policy or adjust the README command.
- **OpenAQ key:** the release workflow passes `OPENAQ_API_KEY` via `--dart-define`; the workflow itself correctly notes that this is extractable from a distributed APK. Treat it as a public, quota-limited client key, not a secret; restrict/monitor it with the provider or avoid shipping one if possible.

## Verification performed

- Installed and used the repo-pinned **Flutter 3.47.9 / Dart 3.13.7**; fetched dependencies.
- Scoped `dart analyze --fatal-infos` over the app directories, tests, and tools: **no issues found**. A single full-root analyzer invocation exceeded this sandbox's memory/time budget; the repo's documented policy also reserves the full suite for CI.
- Targeted tests passed: database helper, cycle correction, climate service, backup service, update service, notification privacy, and prediction service (including a run with `TZ=Asia/Dhaka`).
- Repository checks passed: manifest/XML/privacy checks, workflow version consistency, Android emulator-script checks, and Bengali font shaping checks.
- `tool/check_pins.py` skipped remote pin reachability because no `GITHUB_TOKEN` was available.
- Did not run the complete test suite or Android APK/emulator build. No Android SDK/`adb` is installed; this matches the repository's CI-first policy for those checks.
- At the end of the original audit, the worktree was clean and temporary timezone probes were removed. The current handoff adds documentation plus two test-only interactions; do not mistake the original audit statement for current git status.
