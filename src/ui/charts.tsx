// Charts are plain SVG with no chart library, so each is a small CustomPainter
// / Canvas port. They draw the data and nothing else: no gridline forests, no
// legends that need reading before the chart can be.

import { motion } from "motion/react";
import { EASE } from "./motion";
import { PV, tint } from "./phase";
import type { PhaseKey } from "@/domain/types";
import type { Estimator } from "@/domain/prediction";
import { MONTHS_SHORT, fmtDM, parseKey } from "@/domain/dates";

/** One lollipop per completed cycle, standing on the average. */
export function LengthChart({ items, mean, sd }: { items: { label: string; days: number }[]; mean: number; sd: number }) {
  const W = 340, H = 196, top = 30, bottom = 34, left = 6, right = 34;
  const devMax = Math.max(...items.map((i) => Math.abs(i.days - mean)), sd);
  const half = Math.max(3, Math.ceil(devMax) + 1);
  const y = (v: number) => top + ((mean + half - v) / (2 * half)) * (H - top - bottom);
  const x = (i: number) => left + ((i + 0.5) / items.length) * (W - left - right);
  const bandTop = y(mean + sd);
  const bandH = y(mean - sd) - bandTop;

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="block w-full overflow-visible" role="img" aria-label="Cycle length for each recorded cycle against the average">
      <rect x={left} y={bandTop} width={W - left - right} height={bandH} rx={10} style={{ fill: "color-mix(in oklab, var(--phase) 16%, transparent)" }} />
      <line x1={left} x2={W - right} y1={y(mean)} y2={y(mean)} stroke="var(--ink-3)" strokeWidth={1.2} strokeDasharray="4 5" />
      <text x={W - right + 6} y={y(mean) + 4} className="fill-ink-2 text-[11px] font-semibold">{mean.toFixed(1)}</text>
      <text x={W - right + 6} y={y(mean + half) + 4} className="fill-ink-3 text-[10.5px]">{Math.round(mean + half)}</text>
      <text x={W - right + 6} y={y(mean - half) + 4} className="fill-ink-3 text-[10.5px]">{Math.round(mean - half)}</text>
      {items.map((it, i) => {
        const up = it.days >= mean;
        return (
          <g key={i}>
            <motion.line
              x1={x(i)} x2={x(i)} y1={y(mean)}
              stroke="var(--ink-2)" strokeWidth={2} strokeLinecap="round"
              initial={{ y2: y(mean) }} animate={{ y2: y(it.days) }}
              transition={{ duration: 0.8, delay: 0.1 + i * 0.07, ease: EASE }}
            />
            <motion.circle
              cx={x(i)} r={7} fill="var(--phase-hero)"
              initial={{ cy: y(mean), opacity: 0 }} animate={{ cy: y(it.days), opacity: 1 }}
              transition={{ duration: 0.8, delay: 0.1 + i * 0.07, ease: EASE }}
            />
            <motion.text
              x={x(i)} y={y(it.days) + (up ? -15 : 26)} textAnchor="middle" className="fill-ink text-[12.5px] font-semibold tnum"
              initial={{ opacity: 0 }} animate={{ opacity: 1 }}
              transition={{ duration: 0.6, delay: 0.6 + i * 0.07 }}
            >
              {it.days}
            </motion.text>
            <text x={x(i)} y={H - 8} textAnchor="middle" className="fill-ink-2 text-[11.5px]">{it.label}</text>
          </g>
        );
      })}
    </svg>
  );
}

/** The three estimators as dots on one shared scale, with the fused answer below. */
export function EstimatorRows({ estimators, fused }: { estimators: Estimator[]; fused: number }) {
  const vals = [...estimators.map((e) => e.days), fused];
  const lo = Math.floor(Math.min(...vals)) - 2;
  const hi = Math.ceil(Math.max(...vals)) + 2;
  const pos = (v: number) => ((v - lo) / (hi - lo)) * 100;
  const Row = ({ label, note, v, strong }: { label: string; note?: string; v: number; strong?: boolean }) => (
    <div className="grid grid-cols-[1fr_auto] items-center gap-x-4 gap-y-2.5">
      <div className="min-w-0">
        <div className={strong ? "text-[16px] font-semibold" : "text-[15px] font-medium"}>{label}</div>
        {note && <div className="truncate text-[12.5px] text-ink-2">{note}</div>}
      </div>
      <div className="tnum text-[15px] font-semibold">{v.toFixed(strong ? 0 : 1)} <span className="font-normal text-ink-2">days</span></div>
      <div className="relative col-span-2 h-2 rounded-full bg-paper-2">
        <motion.span
          className={strong ? "absolute top-1/2 size-[18px] -translate-x-1/2 -translate-y-1/2 rounded-full bg-phase-hero ring-4 ring-card" : "absolute top-1/2 size-3.5 -translate-x-1/2 -translate-y-1/2 rounded-full bg-ink-2"}
          initial={{ left: "50%", opacity: 0 }}
          animate={{ left: `${pos(v)}%`, opacity: 1 }}
          transition={{ duration: 0.9, ease: EASE, delay: 0.1 }}
        />
      </div>
    </div>
  );
  return (
    <div className="space-y-5">
      {estimators.map((e) => <Row key={e.id} label={e.label} note={e.note} v={e.days} />)}
      <div className="h-px bg-line" />
      <Row label="Fused estimate" note="Rounded to a whole day" v={fused} strong />
    </div>
  );
}

/** Heat index over the last 30 days with each day's estimated phase drawn behind it. */
export function HeatChart({
  history, phaseAt, todayKey,
}: {
  history: { date: string; heatIndex: number }[];
  phaseAt: (date: string) => PhaseKey | null;
  todayKey: string;
}) {
  const W = 340, H = 176, top = 14, bottom = 26, left = 4, right = 34;
  const vals = history.map((h) => h.heatIndex);
  const lo = Math.floor(Math.min(...vals) - 2);
  const hi = Math.ceil(Math.max(...vals) + 2);
  const n = history.length;
  const bw = (W - left - right) / n;
  const x = (i: number) => left + (i + 0.5) * bw;
  const y = (v: number) => top + ((hi - v) / (hi - lo)) * (H - top - bottom);
  const line = history.map((h, i) => `${i ? "L" : "M"}${x(i).toFixed(1)} ${y(h.heatIndex).toFixed(1)}`).join(" ");
  const area = `${line} L${x(n - 1).toFixed(1)} ${H - bottom} L${x(0).toFixed(1)} ${H - bottom} Z`;
  const ti = history.findIndex((h) => h.date === todayKey);
  const first = parseKey(history[0].date);

  return (
    <svg viewBox={`0 0 ${W} ${H}`} className="block w-full overflow-visible" role="img" aria-label="Heat index for the last 30 days with cycle phases behind it">
      {history.map((h, i) => {
        const p = phaseAt(h.date);
        return p ? <rect key={h.date} x={left + i * bw} y={top} width={bw + 0.5} height={H - top - bottom} fill={tint(p, 20)} /> : null;
      })}
      <path d={area} fill="var(--ink)" opacity={0.07} />
      <motion.path
        d={line} fill="none" stroke="var(--ink)" strokeWidth={2} strokeLinejoin="round" strokeLinecap="round"
        initial={{ pathLength: 0 }} animate={{ pathLength: 1 }} transition={{ duration: 1.3, ease: EASE }}
      />
      {ti >= 0 && (
        <g>
          <line x1={x(ti)} x2={x(ti)} y1={top} y2={H - bottom} stroke="var(--ink)" strokeWidth={1} strokeDasharray="3 3" opacity={0.5} />
          <circle cx={x(ti)} cy={y(history[ti].heatIndex)} r={5} fill="var(--phase-hero)" stroke="var(--card)" strokeWidth={2.5} />
        </g>
      )}
      <text x={W - right + 6} y={top + 8} className="fill-ink-3 text-[10.5px]">{hi}°</text>
      <text x={W - right + 6} y={H - bottom} className="fill-ink-3 text-[10.5px]">{lo}°</text>
      <text x={left} y={H - 6} className="fill-ink-2 text-[11.5px]">{fmtDM(first)}</text>
      <text x={W - right} y={H - 6} textAnchor="end" className="fill-ink-2 text-[11.5px]">Today</text>
    </svg>
  );
}

export const monthLabel = (key: string) => MONTHS_SHORT[parseKey(key).getMonth()];
export const phaseDye = (k: PhaseKey) => PV[k].dye;
