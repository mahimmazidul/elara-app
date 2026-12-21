# The team that ships Elara

Elara is built by one engineer wearing every hat below. This document names
the hats, sources each one's skill set from publicly available references,
records the tooling each role has "installed" (the real toolchain the role
runs), and — the part that matters — lists what each role did in the
2026-12-21 hardening pass. Roles are not decoration: where two roles
disagree, the disagreement is written down, and the tie-breaker is stated.

The split is deliberate and mirrors the product: **eight personas are the
people Elara is for** (the couple and the people around them), and **eight
are the people who build it**. "Don't compact everything in one place"
applies to this document too: the app is phase-driven, the code is
layer-driven, and the team is role-driven.

---

## Part 1 — the people Elara is for

Every screen in Elara is reviewed against these eight before it ships. The
product audit (`AUDIT.md`) established the principle: asking, noticing and
preparing — never surveillance, scores, or hormone-based character reading.
These personas are the acceptance test for that principle.

### 1–2. The husband and the wife

**Who they are.** The two people the app is about. One of them holds the
phone; both live the cycle. The husband uses "Ways to help" and the phase
guide; the wife may log, or may not — "Rather not say" is a real state.

**Sourced skills/behaviors.** Product persona practice: personas encode
goals, behaviors and pain points, not demographics
([TMS role & persona overview](https://tms-outsource.com/blog/posts/software-development-roles-and-responsibilities/)).
**What they check:** every suggestion reads like care, not monitoring; the
wife's data never leaks to a locked screen; the husband can act on the home
screen without opening a manual.

**Did this pass:** the notification-privacy gate and the consent withdrawal
promise (`fix(notifications)`) are their acceptance criteria — the
confirmation text now matches the code.

### 3–4. The illiterate husband and the illiterate wife

**Who they are.** The personas that break the most software. Neither reads
comfortably; both recognize icons, colors, and spoken/shaped Bengali.

**Sourced skills/behavior.** Digital-literacy guidance for low-literacy
users: icon-first UI, zero dead-end states, tap targets, no text-only
controls; the app's Bangla face is Hind Siliguri with shaped conjuncts
(repo `tool/` has a HarfBuzz shaping check exactly because unshaped Bengali
is invisible to the Dart suite).

**What they check:** every action is reachable by icon + position memory;
the Log flow, the phase dial and the care rows never require reading a
sentence to *act*; error states explain with an action, not a code.

**Did this pass:** multi-device layout correctness (the whole date and
window-size hardening) is a low-literacy feature: a UI that shifts by one
day or one row between phones destroys position memory.

### 5–6. The doctor husband and the doctor wife

**Who they are.** Medically literate skepters who will spot a wrong claim in
one glance and stop trusting the app forever. One may be the user; the
other is the person whose body the app describes.

**Sourced skills.** Health-content practice: every medical statement
carries a source or is explicitly a calendar estimate (the app already
separates `Prediction` from `Medical guidance`), and fertility language is
never "confirmation" (elara-core's own docstrings state this contract).

**What they check:** `medical_content.dart`, the pregnancy/loss/after-birth
modes, and the fertile-window language ("a guess, not a fertility test").

**Did this pass:** no medical copy changed; the *numbers around* the
medicine did — countdowns, phase days and windows now read the same
calendar on every device, which is a clinical-accuracy fix, not a cosmetic
one (`fix(dates)`).

### 7–8. The husband who loves his wife; the wife who loves her husband

**Who they are.** The tone test. They are the reason the app says "she
told you this" instead of "sensor input logged."

**Sourced skills.** Editorial voice consistency (the repo's `voice_test`
and `claims_test` exist to pin the voice in code).

**What they check:** nothing in the app may reduce the partner to a score;
suggestions lead with what *she said*; the withdrawal and permission copy
keeps the voice even in system dialogs.

**Did this pass:** the permission rationale dialog was written in this
voice ("one phone, no accounts, nothing sent anywhere") and the stale-update
note refuses drama ("GitHub could not be reached just now — this is the
last answer, from an earlier check").

---

## Part 2 — the people who build it

### 9. The professional developer

**Sourced skills.** Programming language depth, system design, code
quality, collaboration; the Flutter-specific practice of keeping layout
decisions in one place ([Flutter responsive practice](https://dev.to/uzairxdev/flutter-responsive-design-for-every-screen-33j0),
[responsive UI failure modes](https://dev.to/mryadavgulshan/building-a-responsive-flutter-ui-that-never-breaks-4j49)).
**Tooling installed:** Flutter 3.47.9 / Dart 3.13.7 (the repo pin), the
`elara_core` git dependency at its pinned commit, sqflite_common_ffi for
real-SQLite tests.

**Did this pass:** the date architecture — one representation for calendar
days (`utcCalendarDay`, engine-facing) and one for app days (local
midnights out of `ElaraResult`), with the boundary between them written
down where it happens.

### 10. The professional UI designer

**Sourced skills.** Design-system integrity: one palette, hierarchy by
weight and ink not boxes, consistent radii (`docs/UI_DIAGNOSIS.md` is the
house textbook). **Rule for this pass, set by the owner: the UI stays as
it is.** The designer's role was therefore audit-only: *no visual redesign
landed*.

**Did this pass:** reviewed every change for visual drift — the permission
rationale and the stale-update note reuse existing type styles and tokens;
no new colors, radii, or patterns. (Suggestions welcomed by the owner are
listed under "Function load" below; none were applied unilaterally.)

### 11. The QA engineer

**Sourced skills.** ISTQB Foundation Level v4.0: test levels and types,
risk-based prioritization, clear defect reports
([ISTQB CTFL syllabus](https://istqb.org/wp-content/uploads/2024/11/ISTQB_CTFL_Syllabus_v4.0.1.pdf));
shift-left practice — QA is in the room while the story is written
([role overview](https://tms-outsource.com/blog/posts/software-development-roles-and-responsibilities/)).
**Tooling installed:** `flutter test` with sharded CI runs, the repo's
`docs/TESTING_POLICY.md` discipline (local = targeted, CI = complete).

**Did this pass:** 5 new/extended suites — `date_keys_test`,
`prediction_calendar_test` (production `compute()` path at 02:00 and
21:00), `notifications_permission_test`, the withdrawal-order contract in
`privacy_data_section_test`, KDF attack tests in `backup_service_test`,
stale-cache tests in `update_service_test`, provenance and v4→v5 migration
tests in `database_helper_test`/`climate_service_test`. Every defect fixed
this pass carries its regression test, per the review handoff's
instructions.

### 12. The professional marketing agent

**Sourced skills.** ASO/store-listing craft: honest claims, screenshots
that are the real product (the repo's screenshots are rendered from the
running build in CI — nothing is a mockup), privacy as a headline feature.

**Did this pass:** kept every public promise true. The README's privacy
claims ("everything stays on one phone") are now enforced by the withdrawal
contract and the permission flow; the update checker no longer overstates
its knowledge.

### 13. The multi-platform APK tester

**Sourced skills.** Device-matrix testing: test at 360/600/840/1280 dp,
text scale to 200%, landscape and foldable widths, breakpoint boundaries
([Flutter responsive design practice](https://dev.to/uzairxdev/flutter-responsive-design-for-every-screen-33j0)).
**Tooling installed:** the Android CI emulator matrix (API 29/33/35),
`tool/screenshots/device_screenshots_test.dart`, the responsive and
text-scale sweeps in `test/`.

**Did this pass:** the time-zone dimension was added to the device matrix —
a device in Dhaka and a device in New York are *different platforms* for a
calendar app. New workflow `date-zones.yml` runs the calendar suite under
`TZ=UTC`, `Asia/Dhaka`, `America/New_York`, `Pacific/Chatham` on every
push.

### 14. The roles a single engineer actually needs (added)

| Role | Why it exists here | Sourced from | Did this pass |
| --- | --- | --- | --- |
| **Security & privacy engineer** | One person holds another's health data; that is a threat model, not a vibe | OWASP MASVS-style mobile threat thinking; the repo's `PRIVACY_MODEL.md` | PBKDF2 workload bound + envelope shape checks at parse; permission ask moved to user intent; withdrawal cancels all scheduled work before deleting |
| **Accessibility specialist** | The illiterate personas are an accessibility requirement | WCAG practice: contrast, scaling, target size (the repo already sweeps 1.3×–2× text) | Verified the sweeps still pass with the date/layout changes; countdown/date consistency is a screen-reader correctness fix too |
| **Localization reviewer (Bangla)** | The audience is Bengali; Latin-shaped Bangla is a shipped bug | The repo's HarfBuzz shaping check as the sourced standard | Confirmed the shaping check and font pipeline untouched by this pass |
| **Release manager** | "Push to main" is a release act | Semantic versioning + the repo's release workflow discipline | Version floors raised to the patched toolchain; `pubspec.lock` regenerated under the pin so `--enforce-lockfile` resolves |
| **DevOps / CI engineer** | "Short memory here, large memory in GitHub Actions" | The repo's `TESTING_POLICY.md` is the sourced rule | New `date-zones.yml` workflow, pinned and checked by `tool/check_workflows.py` |
| **Technical writer** | Stale docs got the last pass in trouble (the handoff named three) | Docs-as-code practice | This file + the handoff update; every claim here is tied to a commit |
| **Product owner / scope guard** | "Some functions is too much" needs an owner, not a bot | Backlog discipline: cut with a reason, never by accident | See "Function load" below — recommendations only; nothing was cut without the owner |
| **Performance engineer** | A restore dialog that pins a CPU is a performance bug too | — | The PBKDF2 ceiling is the performance fix; the isolate prediction path was already right and is now also *correct* |

---

## How the roles tie-break

1. **Privacy beats features.** (Security engineer beats product owner.)
   Withdrawal and permission behavior changed on this rule this pass.
2. **The UI designer is overruled only by the owner.** No redesign shipped
   in this pass. Written suggestions wait in "Function load."
3. **QA beats optimism.** A fix without a regression test does not exist.
   This pass: every register item from `docs/REVIEW_HANDOFF.md` carries a
   test.
4. **The calendar has no opinions.** The developer's date representation
   rules are absolute; the doctor personas verify their output.

## Function load — "some functions is too much"

Recommendations only; the owner decides. Ordered by (effort saved ÷
surprise caused):

1. **Done in this pass (the invisible cuts).** Permission prompts on every
   resume; reschedules that rebuilt a queue from deleted data; an update
   checker that discarded its own cache offline. These were functions doing
   *too much work*, and removing the excess changed no visible feature.
2. **Candidates for a later decision (not done).**
   - *Climate spike notifications* — the heaviest schedule logic for the
     least-used alert. Cutting it would simplify `rescheduleAll` and the
     settings page.
   - *Nakshatra / Hijri layers in the primary reading path* —
     `AUDIT.md` B-07 already recommends relocating them; well built, but
     they dilute the care message. (This touches UI, so it waits.)
   - *Auto-check on start-up* — with the cache now honest, the manual check
     on Settings entry is enough for most users; the toggle could default
     to off.

## Where the sources are

- ISTQB Certified Tester Foundation Level v4.0 syllabus —
  <https://istqb.org/wp-content/uploads/2024/11/ISTQB_CTFL_Syllabus_v4.0.1.pdf>
- Software development roles & responsibilities (dev vs QA, CI/CD,
  shift-left) —
  <https://tms-outsource.com/blog/posts/software-development-roles-and-responsibilities/>
- Flutter responsive design for every screen (breakpoint test practice) —
  <https://dev.to/uzairxdev/flutter-responsive-design-for-every-screen-33j0>
- Building a responsive Flutter UI that never breaks (failure modes) —
  <https://dev.to/mryadavgulshan/building-a-responsive-flutter-ui-that-never-breaks-4j49>

In-repo sources of truth: `AUDIT.md` (product), `docs/REVIEW_HANDOFF.md`
(defect register), `docs/TESTING_POLICY.md` (how verification runs),
`docs/PRIVACY_MODEL.md` (the privacy contract), `docs/UI_DIAGNOSIS.md` (the
design system's reasoning).
