// First run, in two calm steps: ask whether she knows (this is someone else's
// health information), then ask for one date. Neither step is a form.

import { AnimatePresence, motion } from "motion/react";
import { useState } from "react";
import { dateKey } from "@/domain/dates";
import { useToday } from "@/store/hooks";
import { useStore } from "@/store/useStore";
import { MoonGlyph } from "@/ui/MoonGlyph";
import { EASE } from "@/ui/motion";
import { Button } from "@/ui/primitives";
import { DatePicker } from "./log/forms";

const STARS: [number, number, number][] = [
  [12, 18, 1.2], [28, 62, 0.9], [44, 12, 1.4], [70, 34, 1], [88, 14, 1.3], [94, 70, 0.9],
  [8, 80, 1], [58, 86, 1.1], [80, 90, 0.8], [20, 40, 0.8], [66, 8, 0.8], [36, 76, 0.7],
];

function Night() {
  return (
    <div className="grain relative isolate flex h-[38%] min-h-[240px] items-center justify-center overflow-hidden bg-[var(--night)] text-[var(--moonlight)]">
      <svg aria-hidden className="absolute inset-0 h-full w-full opacity-60" preserveAspectRatio="none" viewBox="0 0 100 100">
        {STARS.map(([x, y, r], i) => (
          <circle key={i} cx={x} cy={y} r={r * 0.45} fill="currentColor" opacity={0.35 + (i % 3) * 0.2} />
        ))}
      </svg>
      <motion.div
        initial={{ opacity: 0, scale: 0.88 }}
        animate={{ opacity: 1, scale: 1 }}
        transition={{ duration: 1, ease: EASE }}
        className="relative drop-shadow-[0_0_30px_rgb(246_239_230/0.3)]"
      >
        <MoonGlyph fraction={0.2} size={116} />
      </motion.div>
    </div>
  );
}

export default function Onboarding() {
  const consent = useStore((s) => s.consent);
  const grant = useStore((s) => s.grantConsent);
  const addCycle = useStore((s) => s.addCycle);
  const loadSample = useStore((s) => s.loadSample);
  const today = useToday();
  const [date, setDate] = useState(dateKey(today));
  const [error, setError] = useState<string | null>(null);
  const step = consent ? "date" : "consent";

  return (
    <div className="flex h-full flex-col bg-paper">
      <Night />
      <div className="relative flex-1 overflow-hidden">
        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={step}
            initial={{ opacity: 0, x: 28 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: -28 }}
            transition={{ duration: 0.4, ease: EASE }}
            className="scroll-y absolute inset-0 px-7 pb-[calc(env(safe-area-inset-bottom)+28px)] pt-9"
          >
            {step === "consent" ? (
              <div className="flex min-h-full flex-col">
                <div className="text-[13px] font-semibold uppercase tracking-[0.12em] text-ink-2">Before you start</div>
                <h1 className="display mt-2 text-[36px] font-medium leading-[1.08]">This is someone else’s health information.</h1>
                <p className="mt-4 text-[16.5px] leading-relaxed text-ink-2">
                  Cycle dates stay in this app, on this phone, in storage only Elara can read. It works best when she knows it exists and is happy for it to be used.
                </p>
                <p className="mt-3 text-[14.5px] leading-snug text-ink-2">You can withdraw this at any time from Settings, which also deletes what is stored.</p>
                <div className="mt-auto space-y-3 pt-8">
                  <Button full variant="phase" onClick={() => grant("aware")}>She knows, and this is fine</Button>
                  <p className="px-3 text-center text-[12.5px] leading-snug text-ink-3">Elara cannot check this. It stores your word and the date, so the question is not asked again by accident.</p>
                </div>
              </div>
            ) : (
              <div className="flex min-h-full flex-col">
                <div className="text-[13px] font-semibold uppercase tracking-[0.12em] text-ink-2">Welcome to Elara</div>
                <h1 className="display mt-2 text-[36px] font-medium leading-[1.08]">When did her last period start?</h1>
                <p className="mt-4 text-[16px] leading-relaxed text-ink-2">
                  This one date is enough for a first estimate. More recorded starts make the prediction steadier.
                </p>
                <div className="mt-6">
                  <DatePicker value={date} onChange={(d) => { setDate(d); setError(null); }} direction="past" />
                </div>
                {error && <p role="alert" className="mt-4 rounded-2xl bg-danger/10 px-4 py-3 text-[14.5px] text-danger">{error}</p>}
                <div className="mt-auto space-y-2 pt-8">
                  <Button full variant="phase" onClick={() => { const e = addCycle(date); if (e) setError(e); }}>Confirm</Button>
                  <Button full variant="ghost" onClick={() => loadSample("ovulatory")}>Explore with sample data</Button>
                  <p className="px-3 pt-1 text-center text-[12.5px] leading-snug text-ink-3">
                    Elara estimates from the dates you record: a fertile window is a window, and every estimate carries its margin. For contraception, talk to a clinician.
                  </p>
                </div>
              </div>
            )}
          </motion.div>
        </AnimatePresence>
      </div>
    </div>
  );
}
