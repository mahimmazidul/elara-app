// The floating tab bar. The "+" sits in the middle of the bar and the content
// above it always has room to scroll clear, so it never covers anything.

import { motion } from "motion/react";
import { TABS, useNav, type Tab } from "@/store/nav";
import { cn } from "@/utils/cn";
import { Icon, type IconName } from "./Icon";
import { SPRING } from "./motion";

const META: Record<Tab, { label: string; icon: IconName }> = {
  today: { label: "Today", icon: "today" },
  calendar: { label: "Calendar", icon: "calendar" },
  insights: { label: "Insights", icon: "insights" },
  settings: { label: "Settings", icon: "settings" },
};

export function TabBar() {
  const tab = useNav((s) => s.tab);
  const setTab = useNav((s) => s.setTab);
  const logOpen = useNav((s) => !!s.log);
  const openLog = useNav((s) => s.openLog);
  const closeLog = useNav((s) => s.closeLog);

  const item = (t: Tab) => {
    const on = t === tab;
    return (
      <button
        key={t}
        onClick={() => setTab(t)}
        aria-current={on ? "page" : undefined}
        className="relative flex flex-col items-center justify-center gap-1 pt-1"
      >
        <span className="relative grid h-8 w-[60px] place-items-center">
          {on && <motion.span layoutId="tab-pill" transition={SPRING} className="absolute inset-0 rounded-full bg-accent-soft" />}
          <motion.span animate={{ scale: on ? 1 : 0.94 }} transition={SPRING} className={cn("relative", on ? "text-ink" : "text-ink-2")}>
            <Icon name={META[t].icon} size={23} stroke={on ? 2.1 : 1.7} />
          </motion.span>
        </span>
        <span className={cn("text-[11.5px] leading-none transition-colors", on ? "font-semibold text-ink" : "font-medium text-ink-2")}>{META[t].label}</span>
      </button>
    );
  };

  return (
    <>
      <div className="pointer-events-none absolute inset-x-0 bottom-0 z-20 h-[136px] bg-gradient-to-t from-paper via-paper/80 to-transparent" />
      <nav
        aria-label="Primary"
        className="absolute inset-x-4 bottom-[calc(env(safe-area-inset-bottom)+14px)] z-30 grid h-[76px] grid-cols-5 rounded-[38px] bg-card/90 px-1 shadow-bar backdrop-blur-xl"
      >
        {item(TABS[0])}
        {item(TABS[1])}
        <div className="relative">
          <motion.button
            aria-label={logOpen ? "Close" : "Log something"}
            whileTap={{ scale: 0.9 }}
            animate={{ rotate: logOpen ? 135 : 0 }}
            transition={SPRING}
            onClick={() => (logOpen ? closeLog() : openLog("menu"))}
            className="absolute -top-[18px] left-1/2 grid size-[66px] -translate-x-1/2 place-items-center rounded-full bg-ink text-on-ink shadow-[0_10px_24px_-8px_rgb(0_0_0/0.5)] ring-[6px] ring-paper"
          >
            <Icon name="plus" size={28} stroke={2.2} />
          </motion.button>
        </div>
        {item(TABS[2])}
        {item(TABS[3])}
      </nav>
    </>
  );
}
