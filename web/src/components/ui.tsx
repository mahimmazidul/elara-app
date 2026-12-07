import {
  useEffect,
  useRef,
  type CSSProperties,
  type ElementType,
  type ReactNode,
} from "react";

/** Fades and lifts into place once, the first time it scrolls into view. */
export function Reveal({
  as: Tag = "div",
  delay = 0,
  className = "",
  children,
}: {
  as?: ElementType;
  delay?: number;
  className?: string;
  children: ReactNode;
}) {
  const ref = useRef<HTMLElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (!("IntersectionObserver" in window)) {
      el.setAttribute("data-in", "");
      return;
    }
    const io = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          el.setAttribute("data-in", "");
          io.disconnect();
        }
      },
      { rootMargin: "0px 0px -8% 0px", threshold: 0.04 },
    );
    io.observe(el);
    return () => io.disconnect();
  }, []);

  const Comp = Tag as ElementType;
  return (
    <Comp
      ref={ref}
      className={`reveal ${className}`}
      style={{ "--d": `${delay}ms` } as CSSProperties}
    >
      {children}
    </Comp>
  );
}

type IconProps = { className?: string };

export const IconDownload = ({ className = "" }: IconProps) => (
  <svg
    className={className}
    width="17"
    height="17"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    strokeWidth="2"
    strokeLinecap="round"
    strokeLinejoin="round"
    aria-hidden="true"
  >
    <g className="down">
      <path d="M12 3v12" />
      <path d="m7 11 5 5 5-5" />
    </g>
    <path d="M4 20h16" />
  </svg>
);

export const IconArrowUpRight = ({ className = "" }: IconProps) => (
  <svg
    className={`arrow ${className}`}
    width="15"
    height="15"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    strokeWidth="2"
    strokeLinecap="round"
    strokeLinejoin="round"
    aria-hidden="true"
  >
    <path d="M7 17 17 7" />
    <path d="M8 7h9v9" />
  </svg>
);

/** The mark from the app icon: a crescent, and one gold dot. */
export function Crescent({
  className = "",
  bodyOpacity = 1,
}: IconProps & { bodyOpacity?: number }) {
  return (
    <svg className={className} viewBox="0 0 400 400" aria-hidden="true">
      <defs>
        <mask id="crescent-cut">
          <rect width="400" height="400" fill="#fff" />
          <circle cx="262" cy="168" r="148" fill="#000" />
        </mask>
      </defs>
      <circle
        cx="190"
        cy="214"
        r="160"
        fill="currentColor"
        fillOpacity={bodyOpacity}
        mask="url(#crescent-cut)"
      />
      <circle cx="330" cy="72" r="19" fill="var(--gold)" fillOpacity="0.85" />
    </svg>
  );
}
