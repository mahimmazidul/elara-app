# Reader modes: her, and the person reading about her

Status: **planned, not started.** Decision-ready; every number below was measured
against the tree, not estimated.

## The decision

Today the app has exactly one reader: a partner. Every screen is written to him
about her - "Has her period started?", "Ways to help", "She said this".

The proposal is to let the woman who has the cycle use the same app about
herself, in a voice that is **personal rather than scrubbed-neutral**. Not "Has
a period started?" and not "Period check-in": *Has your period started?* Two
real voices, written by hand, both in the register the app already has.

Nothing here changes the data model, the engine, the layout, or the navigation.
It changes who is speaking, who is being spoken to, and one provenance rule.

## How it ships: two releases, one tree

Decided after the first draft of this document: the two voices are **two APKs
built from this one repository**, not one app with a mode inside it. The partner
build keeps the published application id (`com.mahimmazidul.elara`) so existing
installs update in place; the second is `com.mahimmazidul.elara.herself`, a
separate application with its own database, notifications and reminders. Same
name on the home screen, same design, same code.

That replaces the `reader` setting this document originally proposed, and it is
the better mechanism for three reasons:

* **Neither build can ever show the other's sentences.** The voice is fixed at
  compile time, so there is no state to get wrong and no fallback path where a
  missing self-variant leaks third-person copy onto her own phone.
* **Her version does not have to carry the partner's furniture.** The consent
  gate (*This is someone else's health information*, *She knows, and this is
  fine*) and the partner guide exist because two people are involved. In a
  separate release those are deleted rather than rewritten - which is most of
  the 158 strings this document previously counted as translation work.
* **Releases stop blocking each other.** A wording fix on his side is no longer
  a build she has to sit through.

What the split does **not** do is share data. There is no sync in this app - the
only network calls are the update check and the air-quality lookup - so the two
installs are independent records. That is already true today, and it is the
honest model here: she keeps her own log, he keeps his, and the existing
encrypted backup (`backup_service.dart`, passphrase-protected, restores via
Settings → Restore) is the transfer if someone wants to move a history from one
to the other. The backup carries cycle start dates and lengths only, not
symptoms, notes or settings; widening it is a separate, small change.

One trap comes with publishing two artifacts into one release feed, and it is
now covered by `test/services/update_audience_test.dart`: the in-app update
check picks an APK by matching a substring of its name. Two applications in the
same release means a her build would otherwise offer him his own APK, and since
they are different packages Android installs it *beside* hers instead of
refusing. Artifacts therefore carry the audience token
(`elara-herself-v3.5.25-arm64-v8a.apk`), the partner's keep the historical
name, and `_apkFor` filters on the token before the ABI match.

## What it costs, measured

Multi-word user-visible string literals in `lib/`: **1,518**.

| category | count | share |
| --- | --- | --- |
| already address the reader, or no one | 1,295 | 84% |
| written to a partner about her | 241 | 16% |

Where the 241 live:

| area | strings | notes |
| --- | --- | --- |
| `lib/data/ways_copy.dart` | 61 | the nine help/avoid sets on Today |
| `lib/data/partner_topics.dart` | 40 | the topic shelf |
| `lib/data/partner_phases.dart` | 31 | the four phase guides |
| `lib/services/care_recommender.dart` | 22 | her-cards, chips |
| `lib/data/generic_guidance.dart` | 13 | |
| `lib/screens/preferences/*` | 8 | the provenance UI |
| `lib/screens/today/quiet_today.dart` | 7 | |
| `lib/screens/consent/*` | 6 | **see "not a wording problem"** |
| everything else in `lib/screens` | 53 | labels, sheet copy, reminders |

So: **the app is 84% already usable by her**, and the partner voice is
concentrated in five data files. The strings that Today actually shows are
roughly **83** (ways_copy 61 + care_recommender 22); the remaining ~158 are the
partner guide and its topics shelf.

## Three things that are not a wording change

A pronoun swap breaks on these, and they are the reason this needs a plan
instead of a search-and-replace.

**1. The app already models *whose claim it is*.** `CareBasis` in
`lib/services/care_recommender.dart`:

```dart
herPreference('She said this'),
reportedSymptom('She logged this recently'),
yourObservation('From your notes'),
```

Three sources, ranked - and `preferences_screen.dart` states the rule: **"Only
she can make it a fact."** In partner mode that hierarchy *is* the product: the
partner guesses, she confirms. In her own hands there is no second person to
defer to, and `herPreference` and `yourObservation` become the same thing.

The change is therefore a rule, not a string: when the reader is the subject,
everything logged is confirmed on entry, and the ranking collapses. The
counter that displays `"$herCount from her · $youCount from you"` in
`settings_screen.dart` has no meaning to offer in self mode.

**2. The consent gate asks the wrong person.** `consent_screen.dart` records
"that you said you've talked with her" and offers **"She knows, and this is
fine."** That is a partner's attestation about someone else. She cannot make it
for herself, and the honest self-mode gate is a different question - what data
this device keeps and what leaves it. It needs writing, not rewording.

**3. Some cards exist only because there are two people.** Examples from the
shipped copy:

- `generic_guidance.dart`: "Take something off her list without asking" - in her
  voice this is a different act (do the thing you were avoiding), and it needs a
  source that supports it for her and not for him.
- `partner_phases.dart` luteal skip list: 'Saying "it is just hormones" or
  asking "are you on your period?" in company' - this warns a partner against a
  remark. She does not need warning about her own sentence; what she needs in
  that slot is the thing the app tells *her*, which is not written yet.

Both are real writing jobs, sourced per the existing rule in `ways_copy.dart`
("Nothing here is generated: every claim is one of the sources recorded with
it").

## The mechanism

The release, not a setting, selects the voice; type-checked resolution does the
rest. No string formatting at runtime, no lookup by key name from a map of
literals.

```dart
// app_info.dart - mirrors the Gradle flavor, both derived from one CI variable
static const List<String> audiences = ['partner', 'herself'];
static const String audience = const String.fromEnvironment(
  'ELARA_AUDIENCE',
  defaultValue: 'partner',
);
static bool get isHerself => audience == 'herself';
```

```kotlin
// android/app/build.gradle.kts
flavorDimensions += "audience"
productFlavors {
    create("partner")  { dimension = "audience" }
    create("herself")  { dimension = "audience"; applicationIdSuffix = ".herself" }
}
```

**Chrome (the ~26 short labels): a `Voice` class, not ternaries.** One instance
per audience, chosen at compile time, with a named getter per string, so a
missing self-variant is a compile error rather than a silent English sentence
about a third party on a woman's own phone. Worked pairs:

| getter | partner (today) | self |
| --- | --- | --- |
| `periodStartedQuestion` | Has her period started? | Has your period started? |
| `waysToHelp` | Ways to help | What helps today |
| `waysToAvoid` | Ways to avoid | What to skip today |
| `fromKitchen` | From the kitchen, if she wants | From the kitchen, if you want it |
| `basisHerPreference` | She said this | You said this |
| `basisReportedSymptom` | She logged this recently | You logged this recently |
| `contraceptionOption` | She uses hormonal contraception | You use hormonal contraception |
| `notePrompt` | Note what she felt, and when. | Note what you felt, and when. |
| `lateAka` | Usually this is a cycle that ovulated late, not one that stopped. | Usually you ovulated later than the model guessed - not that something stopped. |

**Advice copy (the ~83 on Today): parallel const tables inside
`ways_copy.dart`.** `WaysCopy` already grew `foods` and `aka` for the late
state; it grows a partner/self pair of `help` and `avoid` lists, and
`waysHelpSuggestions(key, reader)` selects. One file, both voices readable
side by side, which is the only way the two sets stay honest with each other.

`_sets` keys do not change, so `test/widgets/ways_to_avoid_test.dart` keeps
guarding "every state has a skip list and every card cites something" for both
voices automatically once it loops over the reader.

## Stages

**Stage 0 - decide the three non-wording rules.** What the her build's first run
says instead of the consent gate; whether he can still add notes in his build now
that she keeps the primary record; what the `from her / from you` counter becomes
when one of the two people is missing. Everything after depends on these.

**Stage 1 - chrome only, no content written.** `Voice` class,
the ~26 labels, the `CareBasis` collapse, onboarding asks once. Today, Calendar,
Insights, Settings all read correctly to her, with the partner-voiced advice
rows still underneath. Reversible, small, and the first thing worth seeing.

**Stage 2 - the Today rows.** Self variants for the nine `waysKeys` sets: the
four phases, contraception, pregnancy, loss, postpartum, unsure, and `late`.
About 83 strings, each needing a source that speaks to her. This is where the
work actually is. Under the two-release plan there is no fallback, and there had
better not be: a herself build that quietly rendered the partner's set would be
the exact failure this document exists to prevent. A set that is not written yet
means the herself release is not published yet - the APK stays as evidence in the
CI run rather than going out.

**Stage 3 - the guide.** `partner_topics.dart` (40) and `partner_phases.dart`
(31) are the partner's handbook. Either she gets her own handbook (a third
writing job, roughly the same size) or the entry point stops making sense in
self mode. **The standing rule is "do not hide content behind navigation"**, so
"hide the tab" is not an acceptable answer; the plan should end with either new
content or a renamed, rewritten section.

## Where this stands

All three content stages are done, and the mechanism turned out to be one
lookup rather than three parallel sets of files.

**How it works now.** `lib/data/her_voice.dart` holds one map: each sentence as
the partner build renders it, and the same sentence addressed to her.
`Voice.say()` reads it, and the content classes call it at their **read
boundaries** - `waysCopyFor`, the `partnerPhases` list, `partnerTopics`,
`GenericGuidanceTable.forPhase`, `CareRecommender.recommend`, and the enum chips
(`CareBasis`, `PreferenceSource`), which are const and therefore choose between
two literals on `AppInfo.herself` at compile time. Screens were not touched for
this stage: a new card written to a partner is rewritten for her automatically,
because it cannot reach a widget except through one of those doors.

Two things this deliberately does not do. It does not make the rewrite
*optional*: `test/content/voice_test.dart` scans the six content files, and a
third-person sentence with no entry fails the build - the fallback for an unwritten
line exists so a copy edit does not break a test, never so it can ship. And it does
not delete content to fix a voice: the same nine `waysKeys`, the same
40 topic points, and the same 31 phase lines are reachable in both releases, with
identical counts, sources and citations.

**Stage 0**, the three rules: her build's first run keeps a gate and drops the
attestation (see the next section); his build's notes stay his; and the counter
becomes `n stated / n noticed`, which describes the *kind* of claim rather than the
person who made it.

**Stage 3** resolved as "keep the handbook, say whose it is": her build renders
`Voice.guideAudienceNote` at the door of both care screens. A rewritten handbook
would have been a fourth writing job of comparable size, and hiding the tab
breaks the standing rule about content behind navigation.

**First run.** The consent gate in a `herself` build never asks her to attest that
somebody knows: the headline, the shared-decision bullet, the button and the
footnote are all selected on a compile-time constant, so the partner build's
sentences are not merely unused in her APK, they are absent from it. The three
promises stay - where the data lives, that it is hers to decide, and that it can be
withdrawn - and `consent_gate_test` runs under both defines.

**Proved by picture, on the device.** The pair the README gallery is built from
comes from two installs of the same source at the same commit: the partner build
through the push pathway into `docs/screenshots/`, and the herself build through a
`workflow_dispatch` into the artifact `rendered-shots-herself`. Today's hero line
reads *"Mid-cycle days estimated from her recorded history"* on one and
*"…from your recorded history"* on the other; on the emulator the menstrual phase
line reads *"so let her set the rhythm"* against *"so you set the rhythm"*, with
`package="com.mahimmazidul.elara.herself"` in the same dump.

**Typography is part of the copy.** Twelve of the 154 lines arrived from drafting with
a hyphen where the published line has an em dash, or a straight apostrophe where it has
a curly one - invisible to every check until the two builds are put side by side, where
they read as two different firms having set the two apps. The rule the guard enforces is
per line rather than global, because the app's own copy is not uniform: the topic
headings carry `Don't explain her body to her` with a straight quote while other lines
carry `She’s` with a curly one, and a rewrite may also drop the mark entirely
(“She’s asked to leave this alone” becomes “You asked to leave this alone”). So mixing a
line's own marks is what fails, not absence - and since neither build can be tested for
this by looking at one of them alone, `scratch/make_pairs.py` diffs the two CI renders
row by row and crops the rows that differ into `scratch/compare/`.

One caution when reading those pictures against each other: the hero's brown is not
a per-release setting. `HeroBackground` seeds its grain with a fixed constant, but the
dial is mid-animation whenever `pumpAndSettle` lets go, so two renders of the *same*
build differ in tint and in overlapping "Day 10" ghosts - measured at mean RGB
(143,100,40) against (172,139,94) across two partner renders. Compare the words, not
the colour, and prefer a pair rendered on the same day, since the forecast date in
the picture tracks the render date.

## Tests this needs

- `test/widgets/ways_to_avoid_test.dart`: loop the reader alongside `waysKeys`,
  so both voices are held to "two skip items, three help items, every card
  cites something".
- A new assertion that no string in self mode mentions *her* or *she* in the
  third person - a regex over the resolved strings. This is the cheap guard that
  keeps stage 2 honest as copy is added, and it is the test that catches a
  partner sentence left behind in her app.
- The provenance rule: in the herself build a logged card arrives as
  `CareBasis.herPreference`, not `yourObservation` - it is her own account, and
  the rule that ranks a partner's notes below hers has no meaning here.
- First run: the herself build must not reach the partner attestation, and the
  partner build must not be usable without it. Both directions, asserted on the
  compiled flavor rather than on a setting.
- Existing guarantees that must not move: the anti-nag rules in
  `period_confirm_gate_test.dart`, `answeredOn` expiry tied to the estimate, and
  the derived late bound. None of them read the voice; if any of them start
  caring about it, that is a design smell to stop on.

## What is deliberately not proposed

- Neutral copy ("Has a period started?"). That is the outcome of not deciding.
- A second repository. Every fix would have to be applied twice by hand, and the
  two trees would drift within a release or two.

*(Reversed since the first draft: a second **release** is now the plan - two APKs
out of this tree, `partner` and `herself`. What was rejected was a fork; what is
chosen is a build flag. The argument that carried it is that her app should not
carry the consent gate or the partner handbook at all, and a build deletes a
screen more cleanly than a setting can hide one.)*
- Detecting the reader from the user's name, pronoun answers, or anything else.
  The app already has a mode concept (`CycleMode`) that is explicit and hers to
  set; the reader setting should be the same kind of thing.
