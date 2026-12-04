// "Ways to help": a swipeable row of cards, each labelled with where it came
// from. Solid = something she said or reported. Dashed = an estimate. The
// same solid/dashed language is used on the calendar, so it is learned once.

import { motion } from "motion/react";
import { useRef, useState } from "react";
import { BASIS_LABEL, generalFor, isKnown, type CareKind, type CareSuggestion } from "@/domain/care";
import type { PhaseOrUnknown } from "@/domain/types";
import { PHASE_LABEL } from "@/domain/types";
import { cn } from "@/utils/cn";
import { Icon, type IconName } from "@/ui/Icon";
import { SPRING } from "@/ui/motion";
import { Badge, Button, Overline, SectionHeader } from "@/ui/primitives";
import { Sheet } from "@/ui/Sheet";
import { useNav } from "@/store/nav";

const KIND_ICON: Record<CareKind, IconName> = {
  food: "food", activity: "walk", comfort: "warm", gesture: "gift", ask: "message",
  avoid: "avoid", prepare: "care", rest: "rest", weather: "weather", phase: "moon",
};

function Card({ s, onOpen }: { s: CareSuggestion; onOpen: () => void }) {
  const known = isKnown(s.basis);
  return (
    <motion.button
      whileTap={{ scale: 0.975 }}
      transition={SPRING}
      onClick={onOpen}
      className={cn(
        "flex min-h-[236px] w-[84%] max-w-[330px] shrink-0 snap-start flex-col rounded-[30px] p-6 text-left",
        known ? "bg-card shadow-card" : "border border-dashed border-line-strong",
      )}
    >
      <div className="flex items-center justify-between">
        <span
          className={cn(
            "grid size-10 place-items-center rounded-full",
            known ? "bg-phase/20 text-phase-ink" : "text-ink-2 ring-1 ring-line-strong",
          )}
        >
          <Icon name={KIND_ICON[s.kind]} size={20} />
        </span>
        {s.detail && <span className="text-[12.5px] font-medium text-ink-2">{s.detail}</span>}
      </div>
      <h3 className="display mt-5 text-[25px] font-medium leading-[1.14]">{s.title}</h3>
      <p className="mt-2.5 line-clamp-3 text-[15px] leading-snug text-ink-2">{s.body}</p>
      <div className={cn("mt-auto flex items-center gap-1.5 pt-5 text-[13px] font-medium", known ? "text-phase-ink" : "text-ink-2")}>
        <Icon name={known ? "known" : "assumed"} size={16} />
        {BASIS_LABEL[s.basis]}
      </div>
    </motion.button>
  );
}

export function WaysToHelp({ suggestions, phase }: { suggestions: CareSuggestion[]; phase: PhaseOrUnknown }) {
  const [open, setOpen] = useState(false);
  const [idx, setIdx] = useState(0);
  const ref = useRef<HTMLDivElement>(null);

  const onScroll = () => {
    const el = ref.current;
    if (!el) return;
    const card = el.firstElementChild as HTMLElement | null;
    if (!card) return;
    setIdx(Math.round(el.scrollLeft / (card.offsetWidth + 12)));
  };

  return (
    <section>
      <SectionHeader title="Ways to help" action="See all" onAction={() => setOpen(true)} />
      <div
        ref={ref}
        onScroll={onScroll}
        data-noswipe
        className="no-scrollbar -mx-6 flex snap-x snap-mandatory gap-3 overflow-x-auto scroll-pl-6 px-6 pb-1 pt-1"
      >
        {suggestions.map((s) => (
          <Card key={s.id} s={s} onOpen={() => setOpen(true)} />
        ))}
        <div className="w-3 shrink-0" aria-hidden />
      </div>
      {suggestions.length > 1 && (
        <div className="mt-4 flex justify-center gap-1.5" aria-hidden>
          {suggestions.map((s, i) => (
            <motion.span
              key={s.id}
              animate={{ width: i === idx ? 22 : 6, opacity: i === idx ? 1 : 0.3 }}
              transition={SPRING}
              className="h-1.5 rounded-full bg-ink"
            />
          ))}
        </div>
      )}
      <WaysSheet open={open} onClose={() => setOpen(false)} suggestions={suggestions} phase={phase} />
    </section>
  );
}

function WaysSheet({
  open, onClose, suggestions, phase,
}: { open: boolean; onClose: () => void; suggestions: CareSuggestion[]; phase: PhaseOrUnknown }) {
  const push = useNav((s) => s.push);
  const known = suggestions.filter((s) => isKnown(s.basis));
  const rest = suggestions.filter((s) => !isKnown(s.basis));
  const general = generalFor(phase).slice(0, 3);

  const item = (s: CareSuggestion) => {
    const k = isKnown(s.basis);
    return (
      <div key={s.id} className={cn("rounded-[24px] p-5", k ? "bg-paper-2" : "border border-dashed border-line-strong")}>
        <div className="flex items-center gap-2 text-[12.5px] font-semibold text-ink-2">
          <Icon name={k ? "known" : "assumed"} size={15} className={k ? "text-phase-ink" : undefined} />
          {BASIS_LABEL[s.basis]}
          {s.detail && <span className="font-normal">· {s.detail}</span>}
        </div>
        <h4 className="display mt-2 text-[21px] font-medium leading-tight">{s.title}</h4>
        <p className="mt-1.5 text-[15px] leading-relaxed text-ink-2">{s.body}</p>
      </div>
    );
  };

  return (
    <Sheet
      open={open}
      onClose={onClose}
      title="Ways to help today"
      subtitle="Solid cards are things she told you or reported. Dashed ones are estimates."
      footer={
        phase !== "unknown" && (
          <Button full variant="phase" onClick={() => { onClose(); setTimeout(() => push({ name: "phase", phase }), 180); }}>
            Open the {PHASE_LABEL[phase]} guide
          </Button>
        )
      }
    >
      <div className="space-y-3">
        {known.map(item)}
        {rest.map(item)}
      </div>
      <Overline className="mb-3 mt-9">General guidance, with sources</Overline>
      <div className="space-y-5">
        {general.map((g) => (
          <div key={g.title}>
            <div className="text-[16.5px] font-semibold leading-snug">{g.title}</div>
            <p className="mt-1 text-[15px] leading-relaxed text-ink-2">{g.body}</p>
            <div className="mt-2"><Badge>{g.source}</Badge></div>
          </div>
        ))}
      </div>
      <p className="mt-7 text-[13px] leading-snug text-ink-2">
        A suggestion, not a forecast. What she says matters more than what the calendar says.
      </p>
    </Sheet>
  );
}
