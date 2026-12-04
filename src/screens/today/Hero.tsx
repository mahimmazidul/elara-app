// The one saturated object on Today: phase, where we are in the cycle, and
// when the next period is expected, with its window. Everything else on the
// screen is paper and ink.

import { fmtDM } from "@/domain/dates";
import { historyNote, type Forecast } from "@/domain/prediction";
import { PHASE_LABEL } from "@/domain/types";
import { partnerPhaseFor } from "@/domain/care";
import { CountUp } from "@/ui/motion";
import { Icon } from "@/ui/Icon";
import { MoonGlyph } from "@/ui/MoonGlyph";
import { PhaseDial } from "@/ui/PhaseDial";
import { HERO_BG } from "@/ui/phase";

export function Hero({ fc, onInfo }: { fc: Forecast; onInfo: () => void }) {
  const pg = partnerPhaseFor(fc.phase);
  const late = fc.daysUntil < 0;
  const note = historyNote(fc);
  const day = Math.min(Math.max(fc.cycleDay, 1), fc.cycleLength);
  const n = Math.abs(fc.daysUntil);

  return (
    <section
      className="grain relative isolate overflow-hidden rounded-[40px] px-6 pb-7 pt-5 text-[#fffbf4] shadow-lift"
      style={{ background: HERO_BG }}
    >
      {/* an oversized pair of rings: the moon's orbit, cropped */}
      <svg aria-hidden className="pointer-events-none absolute -right-28 -top-32 opacity-[0.1]" width="400" height="400" viewBox="0 0 400 400" fill="none" stroke="#fff">
        <circle cx="200" cy="200" r="190" strokeWidth="1.2" />
        <circle cx="200" cy="200" r="146" strokeWidth="1" />
        <circle cx="318" cy="92" r="9" fill="#fff" stroke="none" />
      </svg>

      <div className="relative flex items-center justify-between">
        <span className="text-[11.5px] font-semibold uppercase tracking-[0.13em] text-[#fffbf4]/80">Estimated phase</span>
        <button
          onClick={onInfo}
          aria-label="How sure is this estimate?"
          className="-mr-2 grid size-10 place-items-center rounded-full text-[#fffbf4]/85 transition-colors active:bg-white/15"
        >
          <Icon name="info" size={20} />
        </button>
      </div>

      <div className="relative mt-1">
        <PhaseDial cycleDay={day} cycleLength={fc.cycleLength} bleedDays={fc.bleedDays}>
          <MoonGlyph fraction={(day - 1) / fc.cycleLength} size={50} className="text-[#fffbf4]" />
          <div className="display mt-3.5 text-[35px] font-medium leading-none">{PHASE_LABEL[fc.phase]}</div>
          <div className="tnum mt-2 text-[15px] text-[#fffbf4]/80">
            Day <CountUp value={day} duration={0.8} /> of {fc.cycleLength}
          </div>
        </PhaseDial>
      </div>

      {pg && (
        <p className="display relative mx-auto mt-2 max-w-[27ch] text-center text-[18px] italic leading-snug text-[#fffbf4]/90">
          {pg.aka}
        </p>
      )}

      <div className="relative mt-6 flex items-end justify-between gap-4 border-t border-white/20 pt-5">
        <div>
          <div className="text-[11.5px] font-semibold uppercase tracking-[0.12em] text-[#fffbf4]/75">
            {late ? "Period is" : "Next period in"}
          </div>
          <div className="mt-1.5 flex items-baseline gap-2">
            <CountUp value={n} className="display tnum text-[58px] font-medium leading-[0.9]" />
            <span className="text-[17px] text-[#fffbf4]/90">{late ? (n === 1 ? "day late" : "days late") : n === 1 ? "day" : "days"}</span>
          </div>
        </div>
        <div className="pb-1 text-right text-[14px] leading-snug text-[#fffbf4]/80">
          Estimated
          <div className="tnum text-[16px] font-semibold text-[#fffbf4]">
            {fmtDM(fc.nextStart)} ± {fc.windowDays} days
          </div>
        </div>
      </div>

      {note && <p className="relative mt-4 text-[13.5px] leading-snug text-[#fffbf4]/75">{note}</p>}
    </section>
  );
}
