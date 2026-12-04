// Cycle mode: what the app is allowed to claim. A calendar estimate only means
// something when there is an ovulatory cycle to estimate, so this is the user's
// call, stated with the reason, and always reversible.

import { motion } from "motion/react";
import { dateKey } from "@/domain/dates";
import type { CycleMode, PauseReason } from "@/domain/types";
import { useToday } from "@/store/hooks";
import { useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Icon, type IconName } from "@/ui/Icon";
import { AutoHeight, SPRING } from "@/ui/motion";
import { Chip } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { cn } from "@/utils/cn";

const OPTIONS: { mode: CycleMode; icon: IconName; title: string; body: string }[] = [
  {
    mode: "predicting",
    icon: "moon",
    title: "Estimate from recorded history",
    body: "The default. Three estimators run on the period starts you record and agree on a date with a window.",
  },
  {
    mode: "hormonal",
    icon: "pill",
    title: "She uses hormonal contraception",
    body: "Pills, implants, injections and most hormonal IUDs stop ovulation. The bleeding they cause is not the end of a cycle, so Elara stops forecasting.",
  },
  {
    mode: "paused",
    icon: "pause",
    title: "Pause the forecast",
    body: "For pregnancy, a loss, the months after a birth, or anything the app does not need to know. History is kept as it is.",
  },
];
const REASONS: { key: PauseReason; label: string }[] = [
  { key: "pregnancy", label: "Pregnancy" },
  { key: "loss", label: "After a loss" },
  { key: "birth", label: "After a birth" },
  { key: "other", label: "Something else" },
];

export default function CycleModePage() {
  const today = useToday();
  const settings = useStore((s) => s.settings);
  const setSettings = useStore((s) => s.setSettings);
  const show = useToast((s) => s.show);

  const choose = (mode: CycleMode) => {
    if (mode === settings.mode) return;
    const prev = { mode: settings.mode, pauseReason: settings.pauseReason, pausedSince: settings.pausedSince };
    setSettings({
      mode,
      pauseReason: mode === "paused" ? "other" : null,
      pausedSince: mode === "predicting" ? null : dateKey(today),
    });
    show(mode === "predicting" ? "Forecast is back on" : "Forecast paused", { label: "Undo", run: () => setSettings(prev) });
  };

  return (
    <Screen back title="Cycle mode" subtitle="What Elara is allowed to claim. Nothing here diagnoses anything; it is a statement about the forecast, and yours to make.">
      <div className="space-y-4">
        {OPTIONS.map((o) => {
          const on = settings.mode === o.mode;
          return (
            <div key={o.mode}>
              <motion.button
                whileTap={{ scale: 0.985 }}
                transition={SPRING}
                onClick={() => choose(o.mode)}
                role="radio"
                aria-checked={on}
                className={cn("relative block w-full rounded-[28px] p-6 text-left transition-shadow duration-300", on ? "bg-card shadow-card ring-2 ring-phase-hero" : "bg-card/60 ring-1 ring-line")}
              >
                <div className="flex items-start gap-4">
                  <Icon name={o.icon} size={24} className={on ? "text-phase-ink" : "text-ink-2"} />
                  <div className="min-w-0 flex-1">
                    <div className="display text-[21px] font-medium leading-tight">{o.title}</div>
                    <p className="mt-1.5 text-[15px] leading-snug text-ink-2">{o.body}</p>
                  </div>
                  <span className={cn("mt-0.5 grid size-6 shrink-0 place-items-center rounded-full border-2 transition-colors", on ? "border-phase-hero bg-phase-hero" : "border-line-strong")}>
                    <Icon name="check" size={14} stroke={3} className={cn("text-[#fffbf4] transition-opacity", on ? "opacity-100" : "opacity-0")} />
                  </span>
                </div>
              </motion.button>
              {o.mode === "paused" && (
                <AutoHeight>
                  {on && (
                    <div className="flex flex-wrap gap-2 px-2 pt-4">
                      {REASONS.map((r) => (
                        <Chip key={r.key} selected={settings.pauseReason === r.key} onClick={() => setSettings({ pauseReason: r.key })}>
                          {r.label}
                        </Chip>
                      ))}
                    </div>
                  )}
                </AutoHeight>
              )}
            </div>
          );
        })}
      </div>
      <p className="mt-8 px-2 text-[13.5px] leading-snug text-ink-2">
        Whatever you choose, bleeding you log is kept, and the advice that does not depend on a forecast stays on Today.
      </p>
    </Screen>
  );
}
