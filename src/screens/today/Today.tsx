// Today. One saturated hero, one row of care ideas, three quiet tiles.
// Everything else (guidance, sources, the moon, the weather, notes) is a tap
// away instead of a scroll away.

import { useMemo, useState } from "react";
import { fmtDM, fmtLong, fmtWeekday, parseKey, plural, addDays } from "@/domain/dates";
import { recommend } from "@/domain/care";
import { useClimate, useForecast, usePhase, useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Rise } from "@/ui/motion";
import { Button, EmptyState, Overline } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { Sheet } from "@/ui/Sheet";
import { Icon } from "@/ui/Icon";
import { Hero } from "./Hero";
import { Peeks } from "./Peeks";
import { WaysToHelp } from "./Ways";

function useSuggestions() {
  const today = useToday();
  const phase = usePhase();
  const preferences = useStore((s) => s.preferences);
  const symptoms = useStore((s) => s.symptoms);
  const climate = useClimate().today;
  return useMemo(
    () => recommend({ preferences, symptoms, climate, phase, today }),
    [preferences, symptoms, climate, phase, today],
  );
}

export default function Today() {
  const mode = useStore((s) => s.settings.mode);
  const fc = useForecast();
  if (mode !== "predicting") return <QuietToday />;
  if (!fc) {
    return (
      <Screen tabbed title="Today">
        <EmptyState icon="drop" title="Nothing recorded yet" message="Log the day a period started and Elara will begin estimating." />
      </Screen>
    );
  }
  return <TodayContent />;
}

function TodayContent() {
  const today = useToday();
  const fc = useForecast()!;
  const phase = usePhase();
  const suggestions = useSuggestions();
  const [info, setInfo] = useState(false);
  const setTab = useNav((s) => s.setTab);

  return (
    <Screen tabbed eyebrow={`${fmtWeekday(today)}, ${fmtLong(today)}`} title="Today">
      <div className="space-y-11">
        <Rise i={0}>
          <Hero fc={fc} onInfo={() => setInfo(true)} />
        </Rise>
        <Rise i={1}>
          <WaysToHelp suggestions={suggestions} phase={phase} />
        </Rise>
        <Rise i={2}>
          <Peeks />
        </Rise>
        <Rise i={3}>
          <p className="px-4 text-center text-[13px] leading-snug text-ink-2">
            Elara estimates from the dates you record. For contraception, talk to a clinician.
          </p>
        </Rise>
      </div>

      <Sheet open={info} onClose={() => setInfo(false)} title="How sure is this?" subtitle="What the estimate rests on, and what it does not claim.">
        <div className="space-y-6">
          <div className="rounded-[24px] bg-paper-2 p-5">
            <Overline>Next period</Overline>
            <div className="display tnum mt-1.5 text-[28px] font-medium leading-tight">
              {fmtDM(addDays(fc.nextStart, -fc.windowDays))} to {fmtDM(addDays(fc.nextStart, fc.windowDays))}
            </div>
            <p className="mt-1.5 text-[15px] leading-snug text-ink-2">
              Centred on {fmtDM(fc.nextStart)}. A steady history gives a day or two either side; an irregular one gives a week.
            </p>
          </div>
          <p className="text-[15.5px] leading-relaxed text-ink-2">
            The phase is worked out from {plural(fc.intervals.length + 1, "recorded start")}. Three estimators run on those dates and agree on a
            cycle length of {fc.cycleLength} days. Where they disagree, the window widens instead of hiding it.
          </p>
          <p className="text-[15.5px] leading-relaxed text-ink-2">
            The score of {Math.round(fc.confidence * 100)}% is a heuristic, not a probability. A calendar cannot confirm ovulation, and no day is
            made safe by it.
          </p>
          <Button full variant="secondary" onClick={() => { setInfo(false); setTimeout(() => setTab("insights"), 200); }}>
            See how it was made
          </Button>
        </div>
      </Sheet>
    </Screen>
  );
}

/** Shown instead of a countdown when the forecast is switched off, with the reason. */
function QuietToday() {
  const today = useToday();
  const { mode, pauseReason, pausedSince } = useStore((s) => s.settings);
  const setSettings = useStore((s) => s.setSettings);
  const suggestions = useSuggestions();
  const phase = usePhase();

  const copy = (() => {
    if (mode === "hormonal")
      return {
        title: "The forecast is paused while she is on hormonal contraception",
        body: "Pills, implants, injections and most hormonal IUDs stop ovulation. The bleeding they cause is not the end of a cycle, so a date worked out from those days would be a guess about something that is not happening.",
      };
    if (pauseReason === "pregnancy")
      return { title: "Prediction paused", body: "A pregnancy is not a cycle, and counting days through one would be nonsense dressed as arithmetic." };
    if (pauseReason === "loss")
      return { title: "Prediction paused", body: "Nothing here is counting days. Bleeding after a loss does not follow the pattern of a cycle, and a countdown would be both wrong and unkind." };
    if (pauseReason === "birth")
      return { title: "Prediction paused", body: "The months after a birth have their own rhythm. Nothing here is counting days until she is ready for it to." };
    return { title: "Prediction paused", body: "The history is kept exactly as it is. Nothing here is counting days." };
  })();

  return (
    <Screen tabbed eyebrow={`${fmtWeekday(today)}, ${fmtLong(today)}`} title="Today">
      <div className="space-y-11">
        <Rise i={0}>
          <section className="rounded-[36px] bg-card p-7 shadow-card">
            <div className="mb-5 grid size-12 place-items-center rounded-full bg-paper-2 text-ink-2">
              <Icon name="pause" size={22} />
            </div>
            <h2 className="display text-[28px] font-medium leading-[1.12]">{copy.title}</h2>
            <p className="mt-3 text-[15.5px] leading-relaxed text-ink-2">{copy.body}</p>
            <p className="mt-3 text-[15.5px] leading-relaxed text-ink-2">
              Everything else still works. Log the days she bleeds, log how she feels, keep your notes and reminders.
            </p>
            {pausedSince && <p className="mt-4 text-[13.5px] text-ink-2">Quiet since {fmtDM(parseKey(pausedSince))}.</p>}
            <Button variant="phase" className="mt-6" onClick={() => setSettings({ mode: "predicting", pauseReason: null, pausedSince: null })}>
              Start predicting again
            </Button>
          </section>
        </Rise>
        <Rise i={1}>
          <WaysToHelp suggestions={suggestions} phase={phase} />
        </Rise>
        <Rise i={2}>
          <Peeks />
        </Rise>
        <p className="px-4 text-center text-[13px] leading-snug text-ink-2">
          Bleeding you log here is kept either way, and it is still there when a prediction resumes.
        </p>
      </div>
    </Screen>
  );
}
