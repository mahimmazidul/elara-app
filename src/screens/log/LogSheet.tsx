// The "+" button. One sheet, three guided steps; opened from the tab bar it
// starts at a menu, opened from the calendar it jumps straight to the step.

import { AnimatePresence, motion } from "motion/react";
import { useNav, type LogStep } from "@/store/nav";
import { Icon } from "@/ui/Icon";
import { AutoHeight, EASE } from "@/ui/motion";
import { Group, Row } from "@/ui/primitives";
import { Sheet } from "@/ui/Sheet";
import { PeriodForm, PlanForm, SymptomForm } from "./forms";

const TITLES: Record<LogStep, string> = {
  menu: "Log",
  period: "A period start",
  symptom: "A symptom",
  plan: "A plan",
};

export function LogSheet() {
  const log = useNav((s) => s.log);
  const openLog = useNav((s) => s.openLog);
  const closeLog = useNav((s) => s.closeLog);
  const step = log?.step ?? "menu";
  const date = log?.date;

  return (
    <Sheet
      open={!!log}
      onClose={closeLog}
      title={TITLES[step]}
      subtitle={step === "menu" ? "What would you like to write down?" : undefined}
    >
      <AutoHeight>
        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={step}
            initial={{ opacity: 0, x: step === "menu" ? -16 : 16 }}
            animate={{ opacity: 1, x: 0 }}
            exit={{ opacity: 0, x: step === "menu" ? 16 : -16 }}
            transition={{ duration: 0.22, ease: EASE }}
          >
            {step === "menu" && (
              <Group>
                <Row icon="drop" title="A period start" subtitle="Choose the day it began." onClick={() => openLog("period", date)} />
                <Row icon="bandage" title="A symptom" subtitle="Note what she felt, and when." onClick={() => openLog("symptom", date)} />
                <Row icon="notes" title="A plan" subtitle="Something to remember or prepare." onClick={() => openLog("plan", date)} />
              </Group>
            )}
            {step === "period" && <PeriodForm defaultDate={date} onDone={closeLog} />}
            {step === "symptom" && <SymptomForm defaultDate={date} onDone={closeLog} />}
            {step === "plan" && <PlanForm defaultDate={date} onDone={closeLog} />}
            {step !== "menu" && !date && (
              <button onClick={() => openLog("menu")} className="mx-auto mt-5 flex items-center gap-1 text-[14.5px] font-semibold text-ink-2">
                <Icon name="back" size={16} /> All options
              </button>
            )}
          </motion.div>
        </AnimatePresence>
      </AutoHeight>
    </Sheet>
  );
}
