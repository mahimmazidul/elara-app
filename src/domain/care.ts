// The care recommender: what to suggest today, and WHERE each suggestion came
// from. The ordering encodes the product's rule: what she said outranks what
// she reported, which outranks what you noticed, which outranks the weather,
// which outranks the phase. Nothing general can beat something she actually said.

import guidanceData from "@/content/guidance.json";
import phasesData from "@/content/phases.json";
import type { ClimateSnapshot } from "./climate";
import { addDays, parseKey, startOfDay } from "./dates";
import type { PhaseKey, PhaseOrUnknown, Preference, Symptom } from "./types";
import { severityLabel, symptomLabel } from "./types";

export type CareBasis = "her" | "reported" | "observed" | "weather" | "phase" | "general";
export type CareKind =
  | "food" | "activity" | "comfort" | "gesture" | "ask" | "avoid" | "prepare" | "rest" | "weather" | "phase";

export const BASIS_LABEL: Record<CareBasis, string> = {
  her: "She told you this",
  reported: "She reported this recently",
  observed: "You noticed this",
  weather: "Because of today’s weather",
  phase: "From the estimated phase",
  general: "A general idea",
};
/** Known = from her, solid in the UI. Everything else is an assumption, dashed. */
export const isKnown = (b: CareBasis) => b === "her" || b === "reported";

export interface CareSuggestion {
  id: string;
  title: string;
  body: string;
  basis: CareBasis;
  kind: CareKind;
  detail?: string;
  source?: string;
}

export interface PartnerPhase {
  key: PhaseKey;
  name: string;
  timing: string;
  aka: string;
  whatHappens: string;
  doThis: string[];
  skip: string[];
  foods: { name: string; why: string }[];
}
export const partnerPhases = phasesData as PartnerPhase[];
export const partnerPhaseFor = (k: PhaseOrUnknown) => partnerPhases.find((p) => p.key === k) ?? null;

export interface GenericGuidance { title: string; body: string; source: string; citation: string }
export const generalFor = (k: PhaseOrUnknown): GenericGuidance[] => {
  const by = (guidanceData.byPhase as Record<string, GenericGuidance[]>)[k] ?? [];
  return [...by, ...(guidanceData.anyPhase as GenericGuidance[])];
};

const lower = (s: string) => (s ? s[0].toLowerCase() + s.slice(1) : s);
const sentence = (s: string) => (s ? s[0].toUpperCase() + s.slice(1) : s);

/** A short phase prompt: always available, always labelled as an estimate. */
const PHASE_PROMPT: Record<PhaseKey, { title: string; body: string }> = {
  menstrual: {
    title: "Take one thing off her list",
    body: "Dinner, dishes, the shopping, before she has to ask. A hot water bag helps more when you fill it and bring it over.",
  },
  follicular: {
    title: "Ask what she feels like doing this week",
    body: "Energy often steadies after a period, but not always. Offer to handle the details of anything she mentions wanting to do.",
  },
  ovulatory: {
    title: "Consider a date night",
    body: "Ask what would feel welcome; preferences can change. A short version she can leave early is safer than a big evening.",
  },
  luteal: {
    title: "Keep small comforts within reach",
    body: "Tea made, a favourite snack in the house, one task taken all the way off her hands on a tiring day.",
  },
};

export function recommend(args: {
  preferences: Preference[];
  symptoms: Symptom[];
  climate: ClimateSnapshot | null;
  phase: PhaseOrUnknown;
  today: Date;
  limit?: number;
}): CareSuggestion[] {
  const { preferences, symptoms, climate, phase, today, limit = 4 } = args;
  const out: CareSuggestion[] = [];

  const usable = preferences
    .filter((p) => (p.source === "her" ? p.shared : true))
    .sort((a, b) => {
      if ((a.source === "her") !== (b.source === "her")) return a.source === "her" ? -1 : 1;
      if (a.confirmed !== b.confirmed) return a.confirmed ? -1 : 1;
      return b.updatedAt.localeCompare(a.updatedAt);
    });

  const cutoff = addDays(startOfDay(today), -2);
  const active = symptoms
    .filter((s) => parseKey(s.date) >= cutoff && parseKey(s.date) <= today)
    .sort((a, b) => b.severity - a.severity);

  const her = usable.find((p) => p.source === "her");
  if (her) out.push(fromPreference(her, active.length > 0));
  if (active.length) out.push(fromSymptom(active[0]));
  if (!her) {
    const seen = usable.find((p) => p.source === "you");
    if (seen) out.push(fromPreference(seen, active.length > 0));
  }
  // A second personal item, if she gave more than one answer.
  const more = usable.filter((p) => p !== her && p.source === "her" && p.category !== "avoid")[0];
  if (more) out.push(fromPreference(more, false));

  const w = fromClimate(climate);
  if (w) out.push(w);

  if (phase !== "unknown") {
    const p = PHASE_PROMPT[phase];
    out.push({ id: "phase", title: p.title, body: p.body, basis: "phase", kind: "phase" });
  }
  if (!out.length) {
    out.push({
      id: "ask",
      title: "Ask one small question",
      body: "Nothing has been written down about what she likes yet. “Would you like quiet, company, or something from the kitchen?” is a good place to start.",
      basis: "general",
      kind: "ask",
    });
  }
  const seen = new Set<string>();
  return out.filter((s) => (seen.has(s.title) ? false : (seen.add(s.title), true))).slice(0, limit);
}

function fromPreference(p: Preference, hardDay: boolean): CareSuggestion {
  const basis: CareBasis = p.source === "her" ? "her" : "observed";
  const id = `pref-${p.id}`;
  switch (p.category) {
    case "food":
      return {
        id, basis, kind: "food",
        title: hardDay ? `Offer ${lower(p.value)} without being asked` : `Something she likes: ${lower(p.value)}`,
        body: hardDay
          ? "She is having a hard day and this is something she has said she likes. Making it available is a gesture; whether she wants it now is still hers to decide."
          : "A concrete thing you can prepare or pick up. It costs little and shows you were paying attention.",
      };
    case "comfort":
      return {
        id, basis, kind: "comfort",
        title: `Have ${lower(p.value)} ready`,
        body: "Small practical comforts are easier to accept than offers of help. Put it where she will find it rather than presenting it.",
      };
    case "gesture":
      return { id, basis, kind: "gesture", title: sentence(p.value), body: "A thoughtful gesture she has appreciated before and may welcome again today." };
    case "activity":
    case "dateIdea":
      return {
        id, basis, kind: "activity",
        title: "Plan something close to home",
        body: `She enjoys ${lower(p.value)}. A short version that can be abandoned midway is safer than a big evening.`,
      };
    case "avoid":
      return {
        id, basis, kind: "avoid",
        title: `Give ${lower(p.value)} a miss today`,
        body: "She has asked for this to be left alone. Knowing what not to do is as useful as knowing what to offer.",
      };
    default:
      return { id, basis, kind: "ask", title: "Worth remembering", body: p.value };
  }
}

function fromSymptom(s: Symptom): CareSuggestion {
  const name = symptomLabel(s.kind).toLowerCase();
  const detail = `${symptomLabel(s.kind)}: ${severityLabel(s.kind, s.severity).toLowerCase()}`;
  const base = { id: `sym-${s.id}`, basis: "reported" as const, detail };
  if (s.kind === "bleeding")
    return { ...base, kind: "prepare", title: "Put supplies where she will find them", body: "She recorded bleeding. Restocking without comment tends to land better than asking whether she needs anything." };
  if (s.kind === "mood")
    return { ...base, kind: "gesture", title: "Take something off her plate", body: "She noted feeling low or irritable. Doing a chore quietly removes a decision from her day without asking her to explain anything." };
  if (s.kind === "fatigue")
    return { ...base, kind: "rest", title: "Make rest the easy option", body: "She reported fatigue. Cancel or postpone something rather than asking whether she wants to; the offer still leaves her the work of deciding." };
  const severe = s.severity >= 3;
  return {
    ...base, kind: "ask",
    title: severe ? `Ask what would actually help with the ${name}` : `A quiet check-in about the ${name}`,
    body: severe
      ? "She reported this as severe. Ask directly and be ready to do nothing if that is the answer. Elara cannot tell what is wrong and is not a substitute for seeing someone about it."
      : "She mentioned it recently. A short question in passing is usually more welcome than a plan built around it.",
  };
}

function fromClimate(c: ClimateSnapshot | null): CareSuggestion | null {
  if (!c) return null;
  const base = { basis: "weather" as const, kind: "weather" as const };
  if (c.heatIndex >= 38)
    return { ...base, id: "wx", title: "Keep the day indoors and cool", body: `The heat index is ${Math.round(c.heatIndex)}°C. Suggesting something at home is practical rather than cautious, and it saves her from having to say no to going out.` };
  if (c.pm25 >= 100)
    return { ...base, id: "wx", title: "Close the windows and stay in", body: `Air quality is poor today at ${Math.round(c.pm25)} µg/m³. A reason to keep plans indoors that has nothing to do with her.` };
  if (c.heatIndex >= 33)
    return { ...base, id: "wx", title: "Have cold water and something light ready", body: "It is warm enough to be draining. Small preparations are more useful than asking whether she is too hot." };
  return null;
}
