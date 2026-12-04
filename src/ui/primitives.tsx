// The component vocabulary. Each export here has a direct native twin
// (Card -> a rounded Container, Group/Row -> a grouped list, Sheet -> a modal
// bottom sheet, Toggle -> Switch, Segmented -> SegmentedButton). Keep screens
// built from these and a native port is mostly renaming.

import { motion, type HTMLMotionProps } from "motion/react";
import { Children, Fragment, useId, useState, type ReactNode } from "react";
import { cn } from "@/utils/cn";
import { Icon, type IconName } from "./Icon";
import { AutoHeight, SOFT, SPRING } from "./motion";

export function Overline({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <div className={cn("text-[11.5px] font-semibold uppercase tracking-[0.1em] text-ink-2", className)}>
      {children}
    </div>
  );
}

export function Hairline({ className }: { className?: string }) {
  return <div className={cn("h-px w-full bg-line", className)} />;
}

type CardTone = "raised" | "flat" | "dashed" | "sunken";
export function Card({
  children,
  className,
  tone = "raised",
  onClick,
}: {
  children: ReactNode;
  className?: string;
  tone?: CardTone;
  onClick?: () => void;
}) {
  const tones: Record<CardTone, string> = {
    raised: "bg-card shadow-card",
    flat: "bg-card ring-1 ring-line",
    dashed: "border border-dashed border-line-strong",
    sunken: "bg-paper-2",
  };
  const cls = cn("rounded-[28px]", tones[tone], className);
  if (onClick)
    return (
      <motion.button whileTap={{ scale: 0.985 }} transition={SPRING} onClick={onClick} className={cn(cls, "block w-full text-left")}>
        {children}
      </motion.button>
    );
  return <div className={cls}>{children}</div>;
}

/** A small heading above a group, with an optional action on the right. */
export function SectionHeader({
  title,
  action,
  onAction,
  className,
}: {
  title: string;
  action?: string;
  onAction?: () => void;
  className?: string;
}) {
  return (
    <div className={cn("mb-3 flex items-baseline justify-between px-1", className)}>
      <h2 className="display text-[22px] font-medium leading-tight">{title}</h2>
      {action && (
        <button onClick={onAction} className="-mr-1 rounded-full px-2 py-1 text-[14px] font-semibold text-phase-ink">
          {action}
        </button>
      )}
    </div>
  );
}

/** A grouped list: one card, hairlines between rows, optional label and footer. */
export function Group({
  label,
  footer,
  children,
  className,
}: {
  label?: string;
  footer?: ReactNode;
  children: ReactNode;
  className?: string;
}) {
  const rows = Children.toArray(children).filter(Boolean);
  return (
    <section className={className}>
      {label && <Overline className="mb-2.5 px-1.5">{label}</Overline>}
      <div className="overflow-hidden rounded-[28px] bg-card shadow-card">
        {rows.map((r, i) => (
          <Fragment key={i}>
            {i > 0 && <div className="mx-5 h-px bg-line" />}
            {r}
          </Fragment>
        ))}
      </div>
      {footer && <p className="mt-3 px-2 text-[13.5px] leading-snug text-ink-2">{footer}</p>}
    </section>
  );
}

export function Row({
  icon,
  title,
  subtitle,
  value,
  onClick,
  trailing,
  chevron,
  danger,
  className,
}: {
  icon?: IconName;
  title: ReactNode;
  subtitle?: ReactNode;
  value?: ReactNode;
  onClick?: () => void;
  trailing?: ReactNode;
  chevron?: boolean;
  danger?: boolean;
  className?: string;
}) {
  const showChevron = chevron ?? (!!onClick && !trailing);
  const inner = (
    <>
      {icon && <Icon name={icon} size={22} className={cn("mt-px shrink-0", danger ? "text-danger" : "text-ink-2")} />}
      <div className="min-w-0 flex-1">
        <div className={cn("text-[17px] font-medium leading-snug", danger && "text-danger")}>{title}</div>
        {subtitle && <div className="mt-0.5 text-[14.5px] leading-snug text-ink-2">{subtitle}</div>}
      </div>
      {value && <div className="shrink-0 text-[15px] text-ink-2">{value}</div>}
      {trailing}
      {showChevron && <Icon name="next" size={20} className="shrink-0 text-ink-3" />}
    </>
  );
  const base = cn("flex w-full items-center gap-4 px-5 py-[17px] text-left min-h-[68px]", className);
  const press = "cursor-pointer transition-colors duration-150 active:bg-ink/[0.045]";
  if (onClick && trailing)
    // A control inside the row: the row cannot itself be a <button>.
    return (
      <div
        role="button"
        tabIndex={0}
        onClick={onClick}
        onKeyDown={(e) => (e.key === "Enter" || e.key === " ") && onClick()}
        className={cn(base, press)}
      >
        {inner}
      </div>
    );
  if (onClick)
    return (
      <button onClick={onClick} className={cn(base, press)}>
        {inner}
      </button>
    );
  return <div className={base}>{inner}</div>;
}

type ButtonVariant = "primary" | "phase" | "secondary" | "ghost" | "danger";
export function Button({
  variant = "primary",
  size = "md",
  full,
  icon,
  className,
  children,
  ...rest
}: {
  variant?: ButtonVariant;
  size?: "sm" | "md";
  full?: boolean;
  icon?: IconName;
  children?: ReactNode;
} & Omit<HTMLMotionProps<"button">, "children">) {
  const variants: Record<ButtonVariant, string> = {
    primary: "bg-ink text-on-ink",
    phase: "bg-phase-hero text-[#fffbf4]",
    secondary: "bg-card text-ink shadow-card",
    ghost: "text-ink",
    danger: "bg-danger/12 text-danger",
  };
  return (
    <motion.button
      whileTap={{ scale: 0.96 }}
      transition={SPRING}
      className={cn(
        "inline-flex items-center justify-center gap-2 rounded-full font-semibold transition-opacity disabled:opacity-40",
        size === "md" ? "h-[52px] px-7 text-[16.5px]" : "h-10 px-5 text-[14.5px]",
        full && "w-full",
        variants[variant],
        className,
      )}
      {...rest}
    >
      {icon && <Icon name={icon} size={size === "md" ? 20 : 18} />}
      {children}
    </motion.button>
  );
}

export function IconButton({
  icon,
  label,
  onClick,
  className,
}: {
  icon: IconName;
  label: string;
  onClick?: () => void;
  className?: string;
}) {
  return (
    <motion.button
      whileTap={{ scale: 0.9 }}
      transition={SPRING}
      aria-label={label}
      onClick={onClick}
      className={cn("grid size-11 place-items-center rounded-full text-ink transition-colors active:bg-ink/[0.06]", className)}
    >
      <Icon name={icon} size={22} />
    </motion.button>
  );
}

export function Toggle({ checked, onChange, label }: { checked: boolean; onChange: (v: boolean) => void; label: string }) {
  return (
    <button
      role="switch"
      aria-checked={checked}
      aria-label={label}
      onClick={() => onChange(!checked)}
      className={cn(
        "flex h-[32px] w-[54px] shrink-0 items-center rounded-full p-[3px] transition-colors duration-300",
        checked ? "justify-end bg-phase-hero" : "justify-start bg-ink/[0.16]",
      )}
    >
      <motion.span layout transition={SPRING} className="size-[26px] rounded-full bg-white shadow-[0_1px_3px_rgb(0_0_0/0.3)]" />
    </button>
  );
}

/** A round tick box. The ring fills, then the tick draws in. */
export function CheckCircle({ checked, onChange, label }: { checked: boolean; onChange: (v: boolean) => void; label: string }) {
  return (
    <motion.button
      role="checkbox"
      aria-checked={checked}
      aria-label={label}
      whileTap={{ scale: 0.86 }}
      transition={SPRING}
      onClick={(e) => { e.stopPropagation(); onChange(!checked); }}
      className="grid size-11 shrink-0 place-items-center"
    >
      <motion.span
        animate={{ backgroundColor: checked ? "var(--phase-hero)" : "rgb(0 0 0 / 0)" }}
        transition={{ duration: 0.22 }}
        className={cn("grid size-7 place-items-center rounded-full border-2 transition-colors", checked ? "border-phase-hero" : "border-line-strong")}
      >
        <motion.svg width="14" height="14" viewBox="0 0 14 14" fill="none" stroke="#fffbf4" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
          <motion.path d="M2.5 7.5l3 3 6-7" initial={false} animate={{ pathLength: checked ? 1 : 0, opacity: checked ? 1 : 0 }} transition={{ duration: 0.25, delay: checked ? 0.08 : 0 }} />
        </motion.svg>
      </motion.span>
    </motion.button>
  );
}

export function Segmented<T extends string>({
  options,
  value,
  onChange,
}: {
  options: { value: T; label: string; icon?: IconName }[];
  value: T;
  onChange: (v: T) => void;
}) {
  const id = useId();
  return (
    <div className="flex rounded-full bg-paper-2 p-1">
      {options.map((o) => {
        const on = o.value === value;
        return (
          <button
            key={o.value}
            onClick={() => onChange(o.value)}
            className={cn("relative flex h-10 flex-1 items-center justify-center gap-1.5 rounded-full text-[14.5px] font-semibold transition-colors", on ? "text-ink" : "text-ink-2")}
          >
            {on && (
              <motion.span layoutId={id} transition={SPRING} className="absolute inset-0 rounded-full bg-card shadow-card" />
            )}
            <span className="relative flex items-center gap-1.5">
              {o.icon && <Icon name={o.icon} size={16} />}
              {o.label}
            </span>
          </button>
        );
      })}
    </div>
  );
}

export function Chip({
  selected,
  onClick,
  children,
  icon,
  className,
}: {
  selected?: boolean;
  onClick?: () => void;
  children: ReactNode;
  icon?: IconName;
  className?: string;
}) {
  return (
    <motion.button
      whileTap={{ scale: 0.95 }}
      transition={SPRING}
      onClick={onClick}
      className={cn(
        "inline-flex h-11 items-center gap-2 rounded-full px-4 text-[15px] font-medium transition-colors duration-200",
        selected ? "bg-ink text-on-ink" : "bg-card text-ink ring-1 ring-line-strong",
        className,
      )}
    >
      {icon && <Icon name={icon} size={17} />}
      {children}
    </motion.button>
  );
}

/**
 * A labelled control. A single input is wrapped in a <label>; a `group` of
 * buttons (chips, a segmented control) is a role=group instead, so tapping its
 * caption can never fall through to the first button.
 */
export function Field({ label, hint, group, children }: { label: string; hint?: string; group?: boolean; children: ReactNode }) {
  const inner = (
    <>
      <div className="mb-2 px-1 text-[13.5px] font-semibold text-ink-2">{label}</div>
      {children}
      {hint && <div className="mt-2 px-1 text-[13px] leading-snug text-ink-2">{hint}</div>}
    </>
  );
  return group ? (
    <div role="group" aria-label={label}>{inner}</div>
  ) : (
    <label className="block">{inner}</label>
  );
}

const inputCls =
  "w-full rounded-2xl bg-paper-2 px-4 py-3.5 text-[16.5px] text-ink placeholder:text-ink-3 outline-none ring-1 ring-transparent transition focus:bg-card focus:ring-phase-ink/60";
export function TextInput(props: React.InputHTMLAttributes<HTMLInputElement>) {
  return <input {...props} className={cn(inputCls, props.className)} />;
}
export function TextArea(props: React.TextareaHTMLAttributes<HTMLTextAreaElement>) {
  return <textarea rows={3} {...props} className={cn(inputCls, "resize-none", props.className)} />;
}

export function Badge({ children, tone = "neutral" }: { children: ReactNode; tone?: "neutral" | "good" | "phase" | "warn" }) {
  const t = {
    neutral: "bg-ink/[0.07] text-ink-2",
    good: "bg-good/15 text-good",
    phase: "bg-phase/20 text-phase-ink",
    warn: "bg-warn/15 text-warn",
  }[tone];
  return <span className={cn("inline-flex items-center gap-1 rounded-full px-2.5 py-1 text-[12px] font-semibold", t)}>{children}</span>;
}

export function EmptyState({ icon, title, message, action }: { icon: IconName; title: string; message: string; action?: ReactNode }) {
  return (
    <div className="flex flex-col items-center px-8 py-14 text-center">
      <div className="mb-5 grid size-16 place-items-center rounded-full bg-paper-2 text-ink-2">
        <Icon name={icon} size={28} />
      </div>
      <div className="display text-[22px] font-medium">{title}</div>
      <p className="mt-2 max-w-[28ch] text-[15.5px] leading-snug text-ink-2">{message}</p>
      {action && <div className="mt-6">{action}</div>}
    </div>
  );
}

/** An explainer that opens in place. Height animates; chevron turns. */
export function Disclosure({ title, children }: { title: string; children: ReactNode }) {
  const [open, setOpen] = useState(false);
  return (
    <div>
      <button onClick={() => setOpen(!open)} className="flex w-full items-center justify-between py-1 text-left text-[14.5px] font-semibold text-phase-ink">
        {title}
        <motion.span animate={{ rotate: open ? 180 : 0 }} transition={SOFT}>
          <Icon name="down" size={18} />
        </motion.span>
      </button>
      <AutoHeight>
        {open && <div className="pt-2 text-[14.5px] leading-relaxed text-ink-2">{children}</div>}
      </AutoHeight>
    </div>
  );
}

/** A caption with a leading dot, for legends. */
export function Dot({ color, dashed, size = 10 }: { color: string; dashed?: boolean; size?: number }) {
  return (
    <span
      className="inline-block shrink-0 rounded-[3px]"
      style={{ width: size, height: size, background: dashed ? "transparent" : color, border: dashed ? `1.5px dashed ${color}` : undefined }}
    />
  );
}
