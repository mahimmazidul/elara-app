// Shared model types. These mirror the tables in the native app's database
// (cycle_entries, symptoms, preferences, care_reminders, settings, consent).

export type PhaseKey = "menstrual" | "follicular" | "ovulatory" | "luteal";
export type PhaseOrUnknown = PhaseKey | "unknown";

export const PHASES: PhaseKey[] = ["menstrual", "follicular", "ovulatory", "luteal"];
export const PHASE_LABEL: Record<PhaseKey, string> = {
  menstrual: "Menstrual",
  follicular: "Follicular",
  ovulatory: "Ovulatory",
  luteal: "Luteal",
};
/** A plain-words timing line shown beside each phase name. */
export const PHASE_TIMING: Record<PhaseKey, string> = {
  menstrual: "During bleeding",
  follicular: "After bleeding, before ovulation",
  ovulatory: "Around ovulation",
  luteal: "After ovulation",
};

export interface CycleEntry {
  id: string;
  /** yyyy-mm-dd of the first day of bleeding */
  start: string;
  /** days of bleeding, when known */
  periodLength?: number;
}

export type SymptomKind =
  | "cramps" | "headache" | "fatigue" | "bloating"
  | "nausea" | "breast" | "mood" | "bleeding";

export const SYMPTOMS: { kind: SymptomKind; label: string }[] = [
  { kind: "cramps", label: "Cramps" },
  { kind: "headache", label: "Headache" },
  { kind: "fatigue", label: "Fatigue" },
  { kind: "bloating", label: "Bloating" },
  { kind: "nausea", label: "Nausea" },
  { kind: "breast", label: "Breast tenderness" },
  { kind: "mood", label: "Low mood or irritability" },
  { kind: "bleeding", label: "Bleeding" },
];
export const symptomLabel = (k: SymptomKind) =>
  SYMPTOMS.find((s) => s.kind === k)?.label ?? k;
export const severityLabel = (k: SymptomKind, sev: 1 | 2 | 3) =>
  sev === 2 ? "Moderate" : k === "bleeding" ? (sev === 1 ? "Light" : "Heavy") : sev === 1 ? "Mild" : "Severe";

export interface Symptom {
  id: string;
  date: string;
  kind: SymptomKind;
  severity: 1 | 2 | 3;
  note?: string;
}

export type PrefCategory = "food" | "activity" | "comfort" | "gesture" | "avoid" | "dateIdea" | "note";
export const PREF_CATEGORIES: { key: PrefCategory; label: string }[] = [
  { key: "food", label: "Food and drink" },
  { key: "activity", label: "Activities" },
  { key: "comfort", label: "Comfort" },
  { key: "gesture", label: "Gestures" },
  { key: "avoid", label: "Better avoided" },
  { key: "dateIdea", label: "Dates" },
  { key: "note", label: "Notes" },
];
export const prefCategoryLabel = (k: PrefCategory) =>
  PREF_CATEGORIES.find((c) => c.key === k)?.label ?? k;

export interface Preference {
  id: string;
  category: PrefCategory;
  value: string;
  /** "her" = she wrote it; "you" = the app holder noticed it */
  source: "her" | "you";
  confirmed: boolean;
  /** only meaningful for her answers: she chose to share it */
  shared: boolean;
  updatedAt: string;
}

export type ReminderKind = "supplies" | "errand" | "evening" | "other";
export const REMINDER_KINDS: { key: ReminderKind; label: string }[] = [
  { key: "supplies", label: "Supplies" },
  { key: "errand", label: "Errand" },
  { key: "evening", label: "An evening" },
  { key: "other", label: "Other" },
];

export interface Reminder {
  id: string;
  title: string;
  date: string;
  kind: ReminderKind;
  done: boolean;
}

export type CycleMode = "predicting" | "hormonal" | "paused";
export type PauseReason = "pregnancy" | "loss" | "birth" | "other";
export type ThemeMode = "system" | "light" | "dark";

export interface Settings {
  mode: CycleMode;
  pauseReason: PauseReason | null;
  pausedSince: string | null;
  theme: ThemeMode;
  notifications: {
    enabled: boolean;
    window: boolean;
    supplies: boolean;
    care: boolean;
    climate: boolean;
    showDetails: boolean;
  };
  location: { label: string; lat: number; lon: number; custom: boolean };
}
