// Prediction: three estimators over recorded period starts, fused into one
// date with an honest window. This is a stand-in with the same contract as
// the native app's `elara-core` engine (ElaraResult): swap the body, keep the
// shape, and every screen keeps working.

import { addDays, diffDays, parseKey, startOfDay } from "./dates";
import type { CycleEntry, PhaseKey } from "./types";

export const DEFAULT_CYCLE = 28;
export const DEFAULT_BLEED = 5;

export interface Estimator {
  id: "recent" | "weighted" | "dispersion";
  label: string;
  note: string;
  days: number;
}

export interface Forecast {
  cycleLength: number;
  /** uncertainty radius in days, not a confidence interval */
  windowDays: number;
  /** a heuristic score 0..1, not a calibrated probability */
  confidence: number;
  mean: number | null;
  sd: number | null;
  /** every recorded interval, oldest first */
  intervals: number[];
  estimators: Estimator[];
  lastStart: Date;
  nextStart: Date;
  daysUntil: number;
  cycleDay: number;
  phase: PhaseKey;
  bleedDays: number;
  /** true when there is not yet an interval to learn from */
  firstEstimate: boolean;
}

const mean = (a: number[]) => a.reduce((x, y) => x + y, 0) / a.length;
const sampleSd = (a: number[]) => {
  if (a.length < 2) return 0;
  const m = mean(a);
  return Math.sqrt(a.reduce((s, x) => s + (x - m) ** 2, 0) / (a.length - 1));
};
const median = (a: number[]) => {
  const s = [...a].sort((x, y) => x - y);
  const h = Math.floor(s.length / 2);
  return s.length % 2 ? s[h] : (s[h - 1] + s[h]) / 2;
};
const clamp = (v: number, lo: number, hi: number) => Math.min(hi, Math.max(lo, v));

export const sortedStarts = (entries: CycleEntry[]) =>
  [...entries].sort((a, b) => a.start.localeCompare(b.start));

export function intervalsOf(entries: CycleEntry[]): number[] {
  const s = sortedStarts(entries);
  const out: number[] = [];
  for (let i = 1; i < s.length; i++) out.push(diffDays(parseKey(s[i].start), parseKey(s[i - 1].start)));
  return out;
}

export function bleedDaysOf(entries: CycleEntry[]): number {
  const lens = entries.map((e) => e.periodLength).filter((n): n is number => !!n);
  return lens.length ? Math.round(mean(lens)) : DEFAULT_BLEED;
}

/**
 * Which phase a cycle day falls in. Ovulation is placed 14 days before the
 * next period; the ovulatory window runs five days before it to one day after.
 * For a 29-day cycle with 5 bleeding days: menstrual 1-5, follicular 6-9,
 * ovulatory 10-16, luteal 17-29.
 */
export function phaseForDay(day: number, cycleLength: number, bleed: number): PhaseKey {
  const ov = Math.max(bleed + 4, cycleLength - 14);
  if (day <= bleed) return "menstrual";
  if (day < ov - 5) return "follicular";
  if (day <= ov + 1) return "ovulatory";
  return "luteal";
}

export function forecast(entries: CycleEntry[], today: Date): Forecast | null {
  const t = startOfDay(today);
  const starts = sortedStarts(entries).filter((e) => parseKey(e.start) <= t);
  if (!starts.length) return null;

  const lastStart = parseKey(starts[starts.length - 1].start);
  const intervals = intervalsOf(starts);
  const usable = intervals.filter((i) => i >= 15 && i <= 120);
  const bleedDays = bleedDaysOf(starts);

  let cycleLength = DEFAULT_CYCLE;
  let windowDays = 7;
  let confidence = 0.3;
  let estimators: Estimator[] = [];
  let m: number | null = null;
  let sd: number | null = null;

  if (usable.length) {
    const recent = mean(usable.slice(-3));
    let wSum = 0;
    let acc = 0;
    [...usable].reverse().slice(0, 6).forEach((v, k) => {
      const w = 0.7 ** k;
      wSum += w;
      acc += w * v;
    });
    const weighted = acc / wSum;
    m = mean(usable);
    // Dispersion is measured over EVERY logged interval, so an irregular
    // history cannot define its own noise away.
    sd = sampleSd(intervals);
    const dispersion = sd > 2.5 ? median(usable.slice(-6)) : m;
    estimators = [
      { id: "recent", label: "Recent mean", note: "The last three cycles", days: recent },
      { id: "weighted", label: "Recency-weighted", note: "Newer cycles count more", days: weighted },
      { id: "dispersion", label: "Dispersion-aware", note: sd > 2.5 ? "Median, because cycles vary" : "Full history, because it is steady", days: dispersion },
    ];
    cycleLength = Math.round(mean(estimators.map((e) => e.days)));
    windowDays = clamp(Math.ceil(sd), 2, 60);
    confidence = clamp(1 - 0.12 * sd - Math.max(0, 6 - usable.length) * 0.01, 0.15, 0.97);
  }

  const nextStart = addDays(lastStart, cycleLength);
  const cycleDay = diffDays(t, lastStart) + 1;
  return {
    cycleLength,
    windowDays,
    confidence,
    mean: m,
    sd,
    intervals,
    estimators,
    lastStart,
    nextStart,
    daysUntil: diffDays(nextStart, t),
    cycleDay,
    phase: phaseForDay(Math.min(cycleDay, cycleLength), cycleLength, bleedDays),
    bleedDays,
    firstEstimate: !usable.length,
  };
}

export interface DayInfo {
  phase: PhaseKey;
  cycleDay: number;
  cycleLength: number;
  /** true when the day lies in a cycle the user actually recorded */
  recorded: boolean;
  /** a recorded period start */
  isStart: boolean;
  /** a projected period start */
  projectedStart: boolean;
}

/** Phase for any calendar day, past or projected. `null` before the first start. */
export function dayInfo(date: Date, entries: CycleEntry[], fc: Forecast | null, today: Date): DayInfo | null {
  const s = sortedStarts(entries);
  if (!s.length) return null;
  let idx = -1;
  for (let i = 0; i < s.length; i++) if (parseKey(s[i].start) <= date) idx = i;
  if (idx < 0) return null;

  const start = parseKey(s[idx].start);
  const offset = diffDays(date, start);
  const bleed = s[idx].periodLength ?? bleedDaysOf(s);
  const isStart = offset === 0;

  if (idx < s.length - 1) {
    const len = diffDays(parseKey(s[idx + 1].start), start);
    const day = offset + 1;
    return { phase: phaseForDay(day, len, bleed), cycleDay: day, cycleLength: len, recorded: true, isStart, projectedStart: false };
  }
  const len = fc?.cycleLength ?? DEFAULT_CYCLE;
  const day = (offset % len) + 1;
  const inCurrent = offset < len;
  return {
    phase: phaseForDay(day, len, bleed),
    cycleDay: day,
    cycleLength: len,
    recorded: diffDays(date, startOfDay(today)) <= 0 && inCurrent,
    isStart,
    projectedStart: !isStart && offset > 0 && offset % len === 0,
  };
}

/** Plain-language notes about the history behind the estimate. */
export function historyNote(fc: Forecast): string | null {
  const n = fc.intervals.length;
  if (fc.firstEstimate) return "One recorded start so far, so this is a first estimate with a wide window.";
  if (n < 3) return `Based on ${n + 1} recorded starts, so the window is wider than it will be.`;
  if ((fc.sd ?? 0) > 4) return `Her cycles vary by about ${Math.round(fc.sd ?? 0)} days, so treat the date loosely.`;
  return null;
}
