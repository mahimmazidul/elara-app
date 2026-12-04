// The wheel: one tick per day of the cycle. Ticks in today's phase are long;
// elapsed ticks are bright; the dot is today and it travels to its place when
// the screen opens. Content (moon, phase name) is centred on top.

import { animate, motion, useMotionValue, useReducedMotion, useTransform } from "motion/react";
import { useEffect, type ReactNode } from "react";
import { phaseForDay } from "@/domain/prediction";

const CREAM = "#fffbf4";
const rad = (d: number) => (d * Math.PI) / 180;

export function PhaseDial({
  cycleDay,
  cycleLength,
  bleedDays,
  size = 292,
  children,
}: {
  cycleDay: number;
  cycleLength: number;
  bleedDays: number;
  size?: number;
  children?: ReactNode;
}) {
  const reduce = useReducedMotion();
  const N = Math.min(cycleLength, 60);
  const c = size / 2;
  const R = c - 22;
  const day = Math.min(Math.max(cycleDay, 1), cycleLength);
  const todayIdx = Math.min(N - 1, Math.floor(((day - 1) / cycleLength) * N));
  const todayPhase = phaseForDay(day, cycleLength, bleedDays);
  const target = ((todayIdx + 0.5) / N) * 360;

  const angle = useMotionValue(reduce ? target : 0);
  useEffect(() => {
    if (reduce) { angle.set(target); return; }
    const a = animate(angle, target, { type: "spring", stiffness: 38, damping: 14, mass: 1.1, delay: 0.45 });
    return () => a.stop();
  }, [target, reduce, angle]);
  const dotR = R + 17;
  const dx = useTransform(angle, (v) => c + dotR * Math.sin(rad(v)));
  const dy = useTransform(angle, (v) => c - dotR * Math.cos(rad(v)));

  return (
    <div className="relative mx-auto" style={{ width: size, height: size }}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} aria-hidden className="absolute inset-0">
        {Array.from({ length: N }, (_, i) => {
          const th = ((i + 0.5) / N) * 360;
          const d = Math.floor((i / N) * cycleLength) + 1;
          const inPhase = phaseForDay(d, cycleLength, bleedDays) === todayPhase;
          const elapsed = i <= todayIdx;
          const isToday = i === todayIdx;
          const len = isToday ? 24 : inPhase ? 17 : 10;
          const r2 = R - len;
          const sx = Math.sin(rad(th));
          const sy = -Math.cos(rad(th));
          const op = isToday ? 1 : elapsed ? (inPhase ? 0.95 : 0.62) : inPhase ? 0.5 : 0.24;
          return (
            <motion.line
              key={i}
              x1={c + R * sx}
              y1={c + R * sy}
              x2={c + r2 * sx}
              y2={c + r2 * sy}
              stroke={CREAM}
              strokeWidth={isToday ? 4 : inPhase ? 3.4 : 2.6}
              strokeLinecap="round"
              initial={{ opacity: 0 }}
              animate={{ opacity: op }}
              transition={{ delay: reduce ? 0 : 0.05 + i * 0.016, duration: 0.5 }}
            />
          );
        })}
        <motion.circle cx={dx} cy={dy} r={4.5} fill={CREAM} />
        <motion.circle cx={dx} cy={dy} r={9} fill="none" stroke={CREAM} strokeOpacity={0.35} strokeWidth={1} />
      </svg>
      <div className="absolute inset-0 flex flex-col items-center justify-center text-center">{children}</div>
    </div>
  );
}
