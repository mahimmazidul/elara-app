// The phase guide: what may be happening, what helps, what to skip, what to
// cook. Written for the partner; every claim states how general it is.

import { AnimatePresence, motion } from "motion/react";
import { useState } from "react";
import { generalFor, partnerPhaseFor } from "@/domain/care";
import { PHASES, PHASE_LABEL, type PhaseKey } from "@/domain/types";
import { usePhase } from "@/store/hooks";
import type { Route } from "@/store/nav";
import { Icon } from "@/ui/Icon";
import { EASE } from "@/ui/motion";
import { HERO_BG, PV } from "@/ui/phase";
import { Badge, Chip, Overline } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

export default function PhasePage({ route }: { route: Extract<Route, { name: "phase" }> }) {
  const current = usePhase();
  const [phase, setPhase] = useState<PhaseKey>(route.phase ?? (current === "unknown" ? "menstrual" : current));
  const pg = partnerPhaseFor(phase)!;

  return (
    <Screen back title="Phase guide" subtitle="Four broad parts of a cycle, and how to make each day easier. A guide, not a forecast of her mood.">
      <div className="space-y-9">
        <div data-noswipe className="no-scrollbar -mx-6 flex gap-2 overflow-x-auto px-6">
          {PHASES.map((k) => (
            <Chip key={k} selected={k === phase} onClick={() => setPhase(k)}>
              <span className="size-2.5 rounded-full" style={{ background: PV[k].dye }} />
              {PHASE_LABEL[k]}
            </Chip>
          ))}
        </div>

        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={phase}
            initial={{ opacity: 0, y: 14 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -6 }}
            transition={{ duration: 0.32, ease: EASE }}
            className="space-y-10"
          >
            <section
              className="grain relative isolate overflow-hidden rounded-[34px] p-7 text-[#fffbf4] shadow-lift"
              style={{ ["--phase-hero" as string]: PV[phase].hero, background: HERO_BG }}
            >
              <div className="flex items-center justify-between">
                <span className="text-[11.5px] font-semibold uppercase tracking-[0.13em] opacity-80">{pg.timing}</span>
                {current === phase && <span className="rounded-full bg-white/20 px-3 py-1 text-[12px] font-semibold">She is here, by the estimate</span>}
              </div>
              <h2 className="display mt-5 text-[42px] font-medium leading-none">{pg.name}</h2>
              <p className="display mt-3 text-[19px] italic leading-snug opacity-90">{pg.aka}</p>
            </section>

            <section>
              <Overline className="mb-3">What may be happening</Overline>
              <p className="text-[17px] leading-relaxed">{pg.whatHappens}</p>
            </section>

            <section>
              <Overline className="mb-4">What helps</Overline>
              <ul className="space-y-4">
                {pg.doThis.map((t) => (
                  <li key={t} className="flex gap-3.5 text-[16.5px] leading-snug">
                    <Icon name="known" size={22} className="mt-0.5 shrink-0 text-good" />
                    {t}
                  </li>
                ))}
              </ul>
            </section>

            <section>
              <Overline className="mb-4">What to skip</Overline>
              <ul className="space-y-4">
                {pg.skip.map((t) => (
                  <li key={t} className="flex gap-3.5 text-[16.5px] leading-snug text-ink-2">
                    <Icon name="avoid" size={22} className="mt-0.5 shrink-0 text-danger" />
                    {t}
                  </li>
                ))}
              </ul>
            </section>

            <section>
              <Overline className="mb-1">From the kitchen</Overline>
              <p className="mb-4 text-[14px] text-ink-2">Offered, never insisted on. How she feels about food is hers to say.</p>
              <div className="space-y-3">
                {pg.foods.map((f) => (
                  <div key={f.name} className="rounded-[24px] bg-card p-5 shadow-card">
                    <div className="display text-[21px] font-medium leading-tight">{f.name}</div>
                    <p className="mt-1 text-[15px] leading-snug text-ink-2">{f.why}</p>
                  </div>
                ))}
              </div>
            </section>

            <section>
              <Overline className="mb-4">General guidance, with sources</Overline>
              <div className="space-y-6">
                {generalFor(phase).slice(0, 3).map((g) => (
                  <div key={g.title}>
                    <div className="text-[16.5px] font-semibold leading-snug">{g.title}</div>
                    <p className="mt-1 text-[15px] leading-relaxed text-ink-2">{g.body}</p>
                    <div className="mt-2.5 flex items-start gap-2">
                      <Badge>{g.source}</Badge>
                      <span className="pt-0.5 text-[12.5px] leading-snug text-ink-3">{g.citation}</span>
                    </div>
                  </div>
                ))}
              </div>
            </section>
          </motion.div>
        </AnimatePresence>
      </div>
    </Screen>
  );
}
