// App state. One persisted store, shaped like the native app's database.
// Every mutation is a named action, so each maps to one repository method
// in a native build (CycleRepository.add, SymptomRepository.remove, ...).

import { create } from "zustand";
import { persist } from "zustand/middleware";
import { addDays, dateKey, diffDays, parseKey, startOfDay } from "@/domain/dates";
import { sampleData } from "@/domain/sample";
import type {
  CycleEntry, PhaseKey, Preference, Reminder, Settings, Symptom,
} from "@/domain/types";

export const uid = (p = "x") => `${p}${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`;

export const defaultSettings: Settings = {
  mode: "predicting",
  pauseReason: null,
  pausedSince: null,
  theme: "system",
  notifications: { enabled: true, window: true, supplies: true, care: true, climate: false, showDetails: false },
  location: { label: "Dhaka, Dhaka", lat: 23.81, lon: 90.41, custom: false },
};

interface Consent { at: string; kind: "aware" | "talked" }

interface State {
  consent: Consent | null;
  cycles: CycleEntry[];
  symptoms: Symptom[];
  preferences: Preference[];
  reminders: Reminder[];
  settings: Settings;
  /** set while the data is the built-in sample, so it can stay anchored to today */
  sample: { phase: PhaseKey; on: string } | null;

  grantConsent: (kind: Consent["kind"]) => void;
  withdraw: () => void;
  loadSample: (phase: PhaseKey) => void;
  anchorSample: (today: Date) => void;

  addCycle: (start: string, periodLength?: number) => string | null;
  moveCycle: (id: string, start: string) => string | null;
  removeCycle: (id: string) => CycleEntry | undefined;
  restoreCycle: (c: CycleEntry) => void;
  replaceCycles: (c: CycleEntry[]) => void;

  saveSymptom: (s: Omit<Symptom, "id"> & { id?: string }) => void;
  removeSymptom: (id: string) => Symptom | undefined;
  restoreSymptom: (s: Symptom) => void;

  savePreference: (p: Omit<Preference, "id" | "updatedAt"> & { id?: string }) => void;
  removePreference: (id: string) => Preference | undefined;
  restorePreference: (p: Preference) => void;

  saveReminder: (r: Omit<Reminder, "id" | "done"> & { id?: string; done?: boolean }) => void;
  toggleReminder: (id: string) => void;
  removeReminder: (id: string) => Reminder | undefined;
  restoreReminder: (r: Reminder) => void;

  setSettings: (patch: Partial<Settings>) => void;
  setNotifications: (patch: Partial<Settings["notifications"]>) => void;
}

const seed = sampleData("ovulatory", new Date());

function validateStart(cycles: CycleEntry[], key: string, ignoreId?: string): string | null {
  const d = parseKey(key);
  if (Number.isNaN(d.getTime())) return "That is not a date.";
  if (diffDays(d, startOfDay(new Date())) > 0) return "A period cannot start in the future.";
  if (d.getFullYear() < 1990) return "That date is too far back.";
  for (const c of cycles) {
    if (c.id === ignoreId) continue;
    const gap = Math.abs(diffDays(d, parseKey(c.start)));
    if (gap === 0) return "That start is already recorded.";
    if (gap < 10) return "That is within 10 days of another recorded start.";
  }
  return null;
}

export const useStore = create<State>()(
  persist(
    (set, get) => ({
      consent: { at: new Date().toISOString(), kind: "aware" },
      ...seed,
      settings: defaultSettings,
      sample: { phase: "ovulatory", on: dateKey(new Date()) },

      grantConsent: (kind) => set({ consent: { at: new Date().toISOString(), kind } }),
      withdraw: () =>
        set((s) => ({
          consent: null, cycles: [], symptoms: [], preferences: [], reminders: [], sample: null,
          settings: { ...defaultSettings, theme: s.settings.theme },
        })),
      loadSample: (phase) =>
        set((s) => ({
          ...sampleData(phase, new Date()),
          consent: s.consent ?? { at: new Date().toISOString(), kind: "aware" },
          settings: { ...s.settings, mode: "predicting", pauseReason: null, pausedSince: null },
          sample: { phase, on: dateKey(new Date()) },
        })),
      anchorSample: (today) => {
        const s = get();
        if (!s.sample) return;
        const delta = diffDays(startOfDay(today), parseKey(s.sample.on));
        if (delta === 0) return;
        const shift = (k: string) => dateKey(addDays(parseKey(k), delta));
        set({
          cycles: s.cycles.map((c) => ({ ...c, start: shift(c.start) })),
          symptoms: s.symptoms.map((x) => ({ ...x, date: shift(x.date) })),
          reminders: s.reminders.map((x) => ({ ...x, date: shift(x.date) })),
          sample: { ...s.sample, on: dateKey(today) },
        });
      },

      addCycle: (start, periodLength) => {
        const err = validateStart(get().cycles, start);
        if (err) return err;
        set((s) => ({ cycles: [...s.cycles, { id: uid("c"), start, periodLength }], sample: null }));
        return null;
      },
      moveCycle: (id, start) => {
        const err = validateStart(get().cycles, start, id);
        if (err) return err;
        set((s) => ({ cycles: s.cycles.map((c) => (c.id === id ? { ...c, start } : c)), sample: null }));
        return null;
      },
      removeCycle: (id) => {
        const gone = get().cycles.find((c) => c.id === id);
        set((s) => ({ cycles: s.cycles.filter((c) => c.id !== id), sample: null }));
        return gone;
      },
      restoreCycle: (c) => set((s) => ({ cycles: [...s.cycles, c] })),
      replaceCycles: (cycles) => set({ cycles, sample: null }),

      saveSymptom: (x) =>
        set((s) => {
          const row: Symptom = { ...x, id: x.id ?? uid("s") };
          return { symptoms: x.id ? s.symptoms.map((o) => (o.id === x.id ? row : o)) : [...s.symptoms, row] };
        }),
      removeSymptom: (id) => {
        const gone = get().symptoms.find((x) => x.id === id);
        set((s) => ({ symptoms: s.symptoms.filter((x) => x.id !== id) }));
        return gone;
      },
      restoreSymptom: (x) => set((s) => ({ symptoms: [...s.symptoms, x] })),

      savePreference: (p) =>
        set((s) => {
          const row: Preference = { ...p, id: p.id ?? uid("p"), updatedAt: new Date().toISOString() };
          return { preferences: p.id ? s.preferences.map((o) => (o.id === p.id ? row : o)) : [...s.preferences, row] };
        }),
      removePreference: (id) => {
        const gone = get().preferences.find((x) => x.id === id);
        set((s) => ({ preferences: s.preferences.filter((x) => x.id !== id) }));
        return gone;
      },
      restorePreference: (p) => set((s) => ({ preferences: [...s.preferences, p] })),

      saveReminder: (r) =>
        set((s) => {
          const row: Reminder = { ...r, id: r.id ?? uid("r"), done: r.done ?? false };
          return { reminders: r.id ? s.reminders.map((o) => (o.id === r.id ? row : o)) : [...s.reminders, row] };
        }),
      toggleReminder: (id) =>
        set((s) => ({ reminders: s.reminders.map((r) => (r.id === id ? { ...r, done: !r.done } : r)) })),
      removeReminder: (id) => {
        const gone = get().reminders.find((x) => x.id === id);
        set((s) => ({ reminders: s.reminders.filter((x) => x.id !== id) }));
        return gone;
      },
      restoreReminder: (r) => set((s) => ({ reminders: [...s.reminders, r] })),

      setSettings: (patch) => set((s) => ({ settings: { ...s.settings, ...patch } })),
      setNotifications: (patch) =>
        set((s) => ({ settings: { ...s.settings, notifications: { ...s.settings.notifications, ...patch } } })),
    }),
    {
      name: "elara.v1",
      version: 1,
      partialize: (s) => ({
        consent: s.consent, cycles: s.cycles, symptoms: s.symptoms, preferences: s.preferences,
        reminders: s.reminders, settings: s.settings, sample: s.sample,
      }),
    },
  ),
);
