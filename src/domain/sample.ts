// A fictional household, anchored to today so the app always opens mid-story.
// The history is steady (29, 30, 28, 29 days) so the window is narrow and the
// uncertainty UI has something honest to say.

import { addDays, dateKey, startOfDay } from "./dates";
import type { CycleEntry, PhaseKey, Preference, Reminder, Symptom } from "./types";

/** Cycle day to land on for each phase (29-day cycle, 5 bleeding days). */
export const SAMPLE_DAY: Record<PhaseKey, number> = {
  menstrual: 2,
  follicular: 7,
  ovulatory: 10,
  luteal: 21,
};

let n = 0;
const id = (p: string) => `${p}${Date.now().toString(36)}${(n++).toString(36)}`;

export function sampleData(phase: PhaseKey, today: Date) {
  const t = startOfDay(today);
  const day = SAMPLE_DAY[phase];
  const last = addDays(t, -(day - 1));
  const gaps = [29, 30, 28, 29];
  const lengths = [5, 4, 5, 5, 5];

  const starts = [last];
  gaps.forEach((g) => starts.unshift(addDays(starts[0], -g)));
  const cycles: CycleEntry[] = starts.map((s, i) => ({ id: id("c"), start: dateKey(s), periodLength: lengths[i] }));

  const now = new Date().toISOString();
  const preferences: Preference[] = [
    { id: id("p"), category: "comfort", value: "the grey blanket, kept warm", source: "her", confirmed: true, shared: true, updatedAt: now },
    { id: id("p"), category: "food", value: "warm khichuri, not spicy", source: "her", confirmed: true, shared: true, updatedAt: now },
    { id: id("p"), category: "gesture", value: "notes rather than phone calls", source: "her", confirmed: true, shared: false, updatedAt: now },
    { id: id("p"), category: "avoid", value: "being asked to choose when she is tired", source: "you", confirmed: false, shared: false, updatedAt: now },
    { id: id("p"), category: "activity", value: "a short walk after Maghrib", source: "you", confirmed: false, shared: false, updatedAt: now },
  ];
  const symptoms: Symptom[] = [
    { id: id("s"), date: dateKey(addDays(t, -1)), kind: "fatigue", severity: 1, note: "Slept badly" },
    { id: id("s"), date: dateKey(addDays(starts[3], 0)), kind: "cramps", severity: 2 },
  ];
  const reminders: Reminder[] = [
    { id: id("r"), title: "Restock pads and fill the hot water bag", date: dateKey(addDays(last, 25)), kind: "supplies", done: false },
    { id: id("r"), title: "Book the quiet table by the window", date: dateKey(addDays(t, 2)), kind: "evening", done: false },
  ];
  return { cycles, preferences, symptoms, reminders };
}
