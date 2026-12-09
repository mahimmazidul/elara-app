# What I changed, and what I only claimed

Written because the question was fair: *"gimme the images updating list u made
and how many u changed? ways to avoid etc its not there"*. **Ways to avoid was
never built.** It was in the plan document and in my summary messages, but no
code was written for it, so it is absent from the app and from every render.

## Not built, despite being described

| Item | Where it was described | Reality |
|---|---|---|
| "Ways to avoid" second row | plan doc §§"One source, two rows", my chat summaries | **No code.** `grep "Ways to avoid"` in the APK: 0 matches. |
| The ⓘ becoming the phase guide | plan doc (later reversed by the user) | Reversed on purpose. ⓘ stays "How sure is this?", which now has phase-specific content. |
| Phase guide Do/Don't split | plan doc, user's answer 3 | **No code.** The guide screen is unchanged. |
| Food items on the home screen | plan doc, user's answer 3 | **No code.** Only arrives if a preference or symptom produces it. |
| Update checker "UA removes the API limit" | user's belief, corrected | UA added, but it does **not** raise the limit. The cache is what helps. |

Note on the plan doc's status board: it was last updated at `6aaedf5` and still
says most of the 12 defects are "not started". That board is stale — the items
below have since shipped. The board is being rewritten to match the code.

## Actually shipped and verified in a render

Each of these was changed in code **and** checked by measuring the committed
screenshot, not by trusting the test.

| Item | Render that shows it |
|---|---|
| Duplicate title removed (compact bar painted while hidden) | `screenshots/settings.png` — was two "Settings", now one |
| Today header: date starts at the top edge, no reserved band | `screenshots/today.png` — first ink y=7px, was 175px |
| Dark sheets take surface *and* ink from the theme | `screenshots/ways-sheet-dark.png`, `screenshots/how-sure-dark.png` — measured RGB 33,30,33 and 33,31,33, were 246,244,241 |
| "How sure is this?" has phase-specific content | `screenshots/how-sure.png`, `screenshots/how-sure-dark.png` |
| About: developer name no longer ellipsised | `screenshots/about.png` |
| Privacy card has a dismiss ✕ | `screenshots/settings.png` |
| Ways row: card width is a ratio, not a 300px cap | `screenshots/today.png` (row is below the fold in CI; pinned by `test/widgets/ways_row_test.dart` at 320/393/800dp) |
| Ways row: no ellipsis on card title or body | same test |
| Remove button on Calendar does not delete (data bug) | not a visual change; pinned by `test/widgets/date_key_lookup_test.dart` |
| Update check cached + conditional request | not visual; `test/services/update_service_test.dart`, 4 cases |

## How many renders

27 of the 28 files in `docs/screenshots/` are real renders; `contact-sheet.png`
is an index of the others. All 27 are regenerated on every commit by the
Screenshots workflow, so they are always current with `main`.

The ones that carry a change from this work: **settings, today, today-dark,
about, how-sure, how-sure-dark, ways-sheet-dark** — 7 renders. Everything else
in the folder is unchanged and only differs from an old copy by having been
regenerated.

## Not fixed

| Item | Why |
|---|---|
| Device screenshots workflow | Red for many releases. The Settings tab never opens in the emulator (`the Settings tab could not be opened`), and 16 of 18 device captures live behind it. Harness bug in `tool/android_ui/capture_screens.sh`, not the app. |
| Notification shade / status bar not transparent | The app draws edge to edge; the system shade is the OS. Needs investigating before claiming anything. |
| "Only one Ways to help card" | The recommender caps at 5 but can only *produce* 2–3 when preferences and symptoms are sparse. Fix is to pad from the phase table so the row always has 4–5. |
