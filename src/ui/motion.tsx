// Motion vocabulary. Three curves and three springs; nothing else animates
// differently. In a native build these become one AnimationSpec set.

import { animate, motion, useReducedMotion } from "motion/react";
import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from "react";

/** The iOS-style decelerating curve used for pushes, sheets and reveals. */
export const EASE = [0.32, 0.72, 0, 1] as const;
export const SPRING = { type: "spring", stiffness: 460, damping: 38, mass: 0.9 } as const;
export const SOFT = { type: "spring", stiffness: 260, damping: 30 } as const;
export const SHEET = { type: "spring", stiffness: 340, damping: 38, mass: 0.95 } as const;

/** A number that counts to its new value instead of jumping. */
export function CountUp({ value, duration = 1, className }: { value: number; duration?: number; className?: string }) {
  const reduce = useReducedMotion();
  const prev = useRef(reduce ? value : 0);
  const [v, setV] = useState(prev.current);
  useEffect(() => {
    if (reduce) { setV(value); prev.current = value; return; }
    const c = animate(prev.current, value, {
      duration,
      ease: [0.22, 1, 0.36, 1],
      onUpdate: (x) => setV(Math.round(x)),
      onComplete: () => { prev.current = value; },
    });
    return () => c.stop();
  }, [value, duration, reduce]);
  return <span className={className}>{v}</span>;
}

/** Animates its own height to fit changing content. */
export function AutoHeight({ children, className }: { children: ReactNode; className?: string }) {
  const inner = useRef<HTMLDivElement>(null);
  const [h, setH] = useState<number | "auto">("auto");
  useLayoutEffect(() => {
    const el = inner.current;
    if (!el) return;
    const ro = new ResizeObserver(() => setH(el.offsetHeight));
    ro.observe(el);
    setH(el.offsetHeight);
    return () => ro.disconnect();
  }, []);
  return (
    <motion.div
      initial={false}
      animate={{ height: h }}
      transition={{ duration: 0.38, ease: EASE }}
      className={className}
      style={{ overflow: "hidden" }}
    >
      <div ref={inner}>{children}</div>
    </motion.div>
  );
}

/** Staggered entrance for a block; index sets the delay. */
export function Rise({ i = 0, children, className }: { i?: number; children: ReactNode; className?: string }) {
  return (
    <div className={`rise ${className ?? ""}`} style={{ ["--i" as string]: i }}>
      {children}
    </div>
  );
}
