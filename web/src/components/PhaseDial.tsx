import { useEffect, useState } from "react";
import { CYCLE_DAYS, PHASES, phaseOfDay, type PhaseKey } from "../data/content";

const C = 320; // centre of the 640 box
const OUTER = 306;

const angleOf = (day: number) => ((day - 1) / CYCLE_DAYS) * 360;

/**
 * A ring of 28 ticks, one per day of a textbook cycle, echoing the app's own
 * dial. The active phase lights up tick by tick; a dot travels to its middle by
 * the shortest way round.
 */
export function PhaseDial({ phase, className = "" }: { phase: PhaseKey; className?: string }) {
  const meta = PHASES.find((p) => p.key === phase) ?? PHASES[1];
  const target = angleOf(meta.mid);
  const [rotation, setRotation] = useState(target);

  useEffect(() => {
    setRotation((r) => {
      const current = ((r % 360) + 360) % 360;
      const delta = ((target - current + 540) % 360) - 180;
      return r + delta;
    });
  }, [target]);

  const boundaries = new Set(PHASES.map((p) => p.from));

  return (
    <svg viewBox="0 0 640 640" className={className} aria-hidden="true" focusable="false">
      <circle cx={C} cy={C} r="246" fill="none" stroke="var(--rule)" strokeWidth="1" />
      <circle
        cx={C}
        cy={C}
        r="190"
        fill="none"
        stroke="var(--rule)"
        strokeWidth="1"
        strokeDasharray="1 7"
        strokeLinecap="round"
      />

      {Array.from({ length: CYCLE_DAYS }, (_, i) => {
        const day = i + 1;
        const on = phaseOfDay(day) === phase;
        const major = boundaries.has(day);
        const length = major ? 36 : 22;
        return (
          <line
            key={day}
            className="dial-tick"
            x1={C}
            y1={C - OUTER}
            x2={C}
            y2={C - OUTER + length}
            transform={`rotate(${angleOf(day)} ${C} ${C})`}
            stroke={on ? "var(--accent)" : "var(--tick)"}
            strokeWidth={on ? 3.5 : 2.5}
            strokeLinecap="round"
            style={{ transitionDelay: `${i * 14}ms` }}
          />
        );
      })}

      <g
        style={{
          transform: `rotate(${rotation}deg)`,
          transformOrigin: `${C}px ${C}px`,
          transition: "transform 1100ms cubic-bezier(0.22, 1, 0.36, 1)",
        }}
      >
        <circle cx={C} cy={C - 246} r="9" fill="var(--accent)" />
        <circle
          cx={C}
          cy={C - 246}
          r="17"
          fill="none"
          stroke="var(--accent)"
          strokeOpacity="0.4"
          strokeWidth="1.5"
        />
      </g>
    </svg>
  );
}
