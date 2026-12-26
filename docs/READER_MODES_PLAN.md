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

A single setting, then type-checked voice resolution. No string formatting at
runtime, no lookup by key name from a map of literals.

```dart
// settings_keys.dart, same pattern as periodAbsentOn
static const String reader = 'reader';   // 'partner' (default) | 'self'

enum Reader {
  partner(hisVoice: true),
  self(hisVoice: false);
}
```

**Chrome (the ~26 short labels): a `Voice` class, not ternaries.** One
instance read from `SettingsProvider`, with a named getter per string, so a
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

**Stage 0 - decide the three non-wording rules.** What she-consent says; whether
the partner can still add notes while the reader is `self`; what the
`from her / from you` counter becomes. Everything after depends on these.

**Stage 1 - chrome only, no content written.** `reader` setting, `Voice` class,
the ~26 labels, the `CareBasis` collapse, onboarding asks once. Today, Calendar,
Insights, Settings all read correctly to her, with the partner-voiced advice
rows still underneath. Reversible, small, and the first thing worth seeing.

**Stage 2 - the Today rows.** Self variants for the nine `waysKeys` sets: the
four phases, contraception, pregnancy, loss, postpartum, unsure, and `late`.
About 83 strings, each needing a source that speaks to her. This is where the
work actually is. Until a set is written, self mode shows the partner set
rather than an empty heading - the failure mode the `late` rows fix already
established is a silent empty section.

**Stage 3 - the guide.** `partner_topics.dart` (40) and `partner_phases.dart`
(31) are the partner's handbook. Either she gets her own handbook (a third
writing job, roughly the same size) or the entry point stops making sense in
self mode. **The standing rule is "do not hide content behind navigation"**, so
"hide the tab" is not an acceptable answer; the plan should end with either new
content or a renamed, rewritten section.

## Tests this needs

- `test/widgets/ways_to_avoid_test.dart`: loop the reader alongside `waysKeys`,
  so both voices are held to "two skip items, three help items, every card
  cites something".
- A new assertion that no string in self mode mentions *her* or *she* in the
  third person - a regex over the resolved strings. This is the cheap guard that
  keeps stage 2 honest as copy is added, and it is the test that catches a
  partner sentence left behind in her app.
- The provenance rule: with `reader = self`, a card she logs arrives with
  `CareBasis.herPreference`, not `yourObservation`.
- Consent: the self gate must not contain the partner attestation, and the
  partner gate must not be reachable without it. Both directions.
- Existing guarantees that must not move: the anti-nag rules in
  `period_confirm_gate_test.dart`, `answeredOn` expiry tied to the estimate, and
  the derived late bound. None of them read the voice; if any of them start
  caring about it, that is a design smell to stop on.

## What is deliberately not proposed

- Neutral copy ("Has a period started?"). That is the outcome of not deciding.
- A second app, or a second build flavour: same data, same screens, so a couple
  using both voices on one device is one setting change.
- Detecting the reader from the user's name, pronoun answers, or anything else.
  The app already has a mode concept (`CycleMode`) that is explicit and hers to
  set; the reader setting should be the same kind of thing.
