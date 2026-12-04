// Three quiet tiles. Each shows the one value people look at and opens a page
// of its own, so Today stays short and the depth is one tap away.

import { motion } from "motion/react";
import type { ReactNode } from "react";
import { addDays, diffDays, parseKey } from "@/domain/dates";
import { moonOn } from "@/domain/moon";
import { useClimate, useToday } from "@/store/hooks";
import { useNav, type Route } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { MoonGlyph } from "@/ui/MoonGlyph";
import { SPRING } from "@/ui/motion";
import { Overline } from "@/ui/primitives";

function Tile({ label, route, children }: { label: string; route: Route; children: ReactNode }) {
  const push = useNav((s) => s.push);
  return (
    <motion.button
      whileTap={{ scale: 0.96 }}
      transition={SPRING}
      onClick={() => push(route)}
      className="flex h-[156px] min-w-0 flex-col justify-between rounded-[28px] bg-card p-[18px] text-left shadow-card"
    >
      <Overline className="text-[11px]">{label}</Overline>
      <div>{children}</div>
    </motion.button>
  );
}

export function Peeks() {
  const today = useToday();
  const symptoms = useStore((s) => s.symptoms);
  const reminders = useStore((s) => s.reminders);
  const climate = useClimate().today;
  const moon = moonOn(today);

  const recent = symptoms.filter((s) => diffDays(today, parseKey(s.date)) >= 0 && diffDays(today, parseKey(s.date)) <= 2).length;
  const planned = reminders.filter((r) => !r.done && parseKey(r.date) >= today && parseKey(r.date) <= addDays(today, 3)).length;
  const total = recent + planned;
  const parts = [recent && `${recent} ${recent === 1 ? "symptom" : "symptoms"}`, planned && `${planned} ${planned === 1 ? "plan" : "plans"}`].filter(Boolean);

  return (
    <section>
      <div className="grid grid-cols-3 gap-3">
        <Tile label="Notes" route={{ name: "notes" }}>
          <div className="display tnum text-[44px] font-medium leading-none">{total || "—"}</div>
          <div className="mt-1.5 text-[13.5px] leading-tight text-ink-2">{parts.length ? parts.join(" · ") : "Nothing noted"}</div>
        </Tile>
        <Tile label="Weather" route={{ name: "weather" }}>
          <div className="display tnum text-[44px] font-medium leading-none">
            {Math.round(climate.heatIndex)}
            <span className="text-[26px] align-top">°</span>
          </div>
          <div className="mt-1.5 text-[13.5px] leading-tight text-ink-2">
            {climate.isFallback ? "Seasonal heat index" : "Heat index"} · PM2.5 {climate.pm25}
          </div>
        </Tile>
        <Tile label="Moon" route={{ name: "moon" }}>
          <MoonGlyph solid fraction={moon.fraction} size={42} />
          <div className="mt-2.5 text-[13.5px] leading-tight text-ink-2">
            {moon.name} · {moon.percent}%
          </div>
        </Tile>
      </div>
    </section>
  );
}
