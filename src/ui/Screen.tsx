// A scrolling screen with a large title that collapses into a compact bar.
// Used for the four tabs (no back button) and for every pushed page.

import { motion, useScroll, useTransform } from "motion/react";
import { useRef, type ReactNode } from "react";
import { cn } from "@/utils/cn";
import { IconButton } from "./primitives";
import { useNav } from "@/store/nav";

export function Screen({
  title,
  eyebrow,
  subtitle,
  action,
  back,
  tabbed,
  children,
}: {
  title: string;
  eyebrow?: ReactNode;
  subtitle?: ReactNode;
  action?: ReactNode;
  back?: boolean;
  tabbed?: boolean;
  children: ReactNode;
}) {
  const ref = useRef<HTMLDivElement>(null);
  const { scrollY } = useScroll({ container: ref });
  const barOpacity = useTransform(scrollY, [34, 78], [0, 1]);
  const pop = useNav((s) => s.pop);

  return (
    <div className="relative h-full">
      {/* compact bar: fades in once the large title has scrolled away */}
      <motion.div
        style={{ opacity: barOpacity }}
        className="pointer-events-none absolute inset-x-0 top-0 z-10 flex h-[calc(64px+env(safe-area-inset-top))] items-end justify-center border-b border-line bg-paper/94 pb-3.5 backdrop-blur-xl"
      >
        <span className="display text-[18px] font-medium">{title}</span>
      </motion.div>
      {back && (
        <div className="absolute left-3 top-[calc(env(safe-area-inset-top)+10px)] z-20">
          <IconButton icon="back" label="Back" onClick={pop} className="bg-card/80 shadow-card backdrop-blur" />
        </div>
      )}

      <div ref={ref} className="scroll-y h-full">
        <header
          className={cn(
            "flex items-end justify-between gap-4 px-6 pb-6",
            back ? "pt-[calc(env(safe-area-inset-top)+76px)]" : "pt-[calc(env(safe-area-inset-top)+36px)]",
          )}
        >
          <div className="min-w-0">
            {eyebrow && <div className="mb-1.5 text-[14px] font-medium text-ink-2">{eyebrow}</div>}
            <h1 className={cn("display font-medium leading-[1.06]", title.length > 24 ? "text-[32px]" : "text-[40px]")}>{title}</h1>
            {subtitle && <p className="mt-2 max-w-[34ch] text-[16px] leading-snug text-ink-2">{subtitle}</p>}
          </div>
          {action && <div className="shrink-0 pb-1">{action}</div>}
        </header>
        <div className={cn("px-6", tabbed ? "pb-[168px]" : "pb-[calc(env(safe-area-inset-bottom)+56px)]")}>{children}</div>
      </div>
    </div>
  );
}
