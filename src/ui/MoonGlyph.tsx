// A moon drawn from a phase fraction (0 new, 0.5 full). The lit part is a
// right semicircle plus a terminator ellipse; waning phases mirror it.

import { useId } from "react";

export function MoonGlyph({
  fraction,
  size = 40,
  className,
  solid,
}: {
  /** 0..1 around the lunar month */
  fraction: number;
  size?: number;
  className?: string;
  /** a real moon: bright part on a dark disc, in either theme. Otherwise it takes currentColor. */
  solid?: boolean;
}) {
  const id = useId();
  const f = ((fraction % 1) + 1) % 1;
  const waning = f >= 0.5;
  const f2 = waning ? 1 - f : f;
  const r = size / 2 - 1.25;
  const c = size / 2;
  const cosA = Math.cos(2 * Math.PI * f2);
  const rx = r * Math.abs(cosA);
  const sweep = cosA > 0 ? 0 : 1;
  const lit = `M ${c} ${c - r} A ${r} ${r} 0 0 1 ${c} ${c + r} A ${rx} ${r} 0 0 ${sweep} ${c} ${c - r} Z`;
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} className={className} aria-hidden>
      <defs>
        <clipPath id={id}>
          <circle cx={c} cy={c} r={r} />
        </clipPath>
      </defs>
      {solid ? (
        <circle cx={c} cy={c} r={r} fill="var(--night)" />
      ) : (
        <circle cx={c} cy={c} r={r} fill="currentColor" opacity={0.14} />
      )}
      <g clipPath={`url(#${id})`}>
        <path d={lit} fill={solid ? "var(--moonlight)" : "currentColor"} transform={waning ? `translate(${size} 0) scale(-1 1)` : undefined} />
      </g>
      <circle cx={c} cy={c} r={r} fill="none" stroke={solid ? "var(--night)" : "currentColor"} strokeWidth={1.2} opacity={solid ? 1 : 0.5} />
    </svg>
  );
}
