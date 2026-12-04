import type { PhaseKey } from "@/domain/types";

/** CSS variable references per phase. Colours live only in index.css. */
export const PV: Record<PhaseKey, { dye: string; ink: string; hero: string }> = {
  menstrual: { dye: "var(--rose)", ink: "var(--rose-ink)", hero: "var(--rose-hero)" },
  follicular: { dye: "var(--sage)", ink: "var(--sage-ink)", hero: "var(--sage-hero)" },
  ovulatory: { dye: "var(--honey)", ink: "var(--honey-ink)", hero: "var(--honey-hero)" },
  luteal: { dye: "var(--violet)", ink: "var(--violet-ink)", hero: "var(--violet-hero)" },
};

/** A soft fill of the phase dye over the card colour, correct in light and dark. */
export const tint = (k: PhaseKey, pct = 18) => `color-mix(in oklab, ${PV[k].dye} ${pct}%, var(--card))`;

/** The lit, slightly lacquered look of the one saturated panel on a screen. */
export const HERO_BG = `radial-gradient(120% 62% at 50% -8%, color-mix(in oklab, var(--phase-hero) 74%, white) 0%, transparent 62%),
  linear-gradient(180deg, var(--phase-hero) 0%, color-mix(in oklab, var(--phase-hero) 80%, black) 100%)`;
