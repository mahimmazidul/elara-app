// Calendar. Filled means recorded, dashed means projected, and the day you
// select opens a panel underneath, so the space below the grid is never empty.

import { AnimatePresence, motion } from "motion/react";
import { useMemo, useState } from "react";
import { dayInfo } from "@/domain/prediction";
import {
  dateKey, diffDays, fmtDM, fmtMonthYear, fmtWeekday, MONTHS, parseKey,
} from "@/domain/dates";
import { hijriOn, moonOn } from "@/domain/moon";
import { PHASES, PHASE_LABEL, severityLabel, symptomLabel } from "@/domain/types";
import { useForecast, useToday } from "@/store/hooks";
import { useNav, useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Icon } from "@/ui/Icon";
import { MoonGlyph } from "@/ui/MoonGlyph";
import { AutoHeight, EASE, SPRING } from "@/ui/motion";
import { PV, tint } from "@/ui/phase";
import { Badge, Button, Dot, IconButton, Overline } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { Sheet } from "@/ui/Sheet";
import { cn } from "@/utils/cn";
import { DatePicker } from "../log/forms";

const WEEK = ["M", "T", "W", "T", "F", "S", "S"];

export default function Calendar() {
  const today = useToday();
  const fc = useForecast();
  const mode = useStore((s) => s.settings.mode);
  const cycles = useStore((s) => s.cycles);
  const symptoms = useStore((s) => s.symptoms);
  const reminders = useStore((s) => s.reminders);
  const openLog = useNav((s) => s.openLog);
  const predicts = mode === "predicting";

  const [month, setMonth] = useState(() => new Date(today.getFullYear(), today.getMonth(), 1));
  const [dir, setDir] = useState<1 | -1>(1);
  const [selected, setSelected] = useState<Date>(today);

  const y = month.getFullYear();
  const m = month.getMonth();
  const lead = (month.getDay() + 6) % 7;
  const dim = new Date(y, m + 1, 0).getDate();
  const cells = Array.from({ length: Math.ceil((lead + dim) / 7) * 7 }, (_, i) => {
    const n = i - lead + 1;
    return n >= 1 && n <= dim ? new Date(y, m, n) : null;
  });

  const starts = useMemo(() => new Set(cycles.map((c) => c.start)), [cycles]);
  const symDays = useMemo(() => new Set(symptoms.map((s) => s.date)), [symptoms]);
  const planDays = useMemo(() => new Set(reminders.filter((r) => !r.done).map((r) => r.date)), [reminders]);

  const go = (d: 1 | -1) => {
    setDir(d);
    setMonth(new Date(y, m + d, 1));
  };
  const isThisMonth = today.getFullYear() === y && today.getMonth() === m;
  const key = `${y}-${m}`;

  return (
    <Screen
      tabbed
      title="Calendar"
      subtitle={predicts ? "Coloured by estimated phase" : "Recorded starts only; the forecast is paused"}
      action={<Button size="sm" icon="plus" onClick={() => openLog("period")}>Period start</Button>}
    >
      <div className="space-y-6">
        <section className="rounded-[34px] bg-card p-4 pb-5 shadow-card">
          <div className="flex items-center justify-between px-1 pb-2">
            <IconButton icon="back" label="Previous month" onClick={() => go(-1)} />
            <button
              onClick={() => { if (!isThisMonth) { setDir(month > today ? -1 : 1); setMonth(new Date(today.getFullYear(), today.getMonth(), 1)); } setSelected(today); }}
              className="flex flex-col items-center leading-tight"
              aria-label="Jump to today"
            >
              <span className="display text-[24px] font-medium">{fmtMonthYear(month)}</span>
              <AnimatePresence>
                {!isThisMonth && (
                  <motion.span initial={{ opacity: 0, height: 0 }} animate={{ opacity: 1, height: "auto" }} exit={{ opacity: 0, height: 0 }} className="overflow-hidden text-[12.5px] font-semibold text-phase-ink">
                    Back to today
                  </motion.span>
                )}
              </AnimatePresence>
            </button>
            <IconButton icon="next" label="Next month" onClick={() => go(1)} />
          </div>

          <div className="mb-1 grid grid-cols-7 px-0.5">
            {WEEK.map((w, i) => (
              <div key={i} className="py-2 text-center text-[12.5px] font-semibold text-ink-3">{w}</div>
            ))}
          </div>

          <motion.div
            data-noswipe
            style={{ touchAction: "pan-y" }}
            onPanEnd={(_, i) => {
              if (Math.abs(i.offset.x) > 56 && Math.abs(i.offset.x) > Math.abs(i.offset.y) * 1.4) go(i.offset.x < 0 ? 1 : -1);
            }}
            className="relative"
          >
            <AutoHeight className="relative">
            <AnimatePresence mode="popLayout" custom={dir} initial={false}>
              <motion.div
                key={key}
                custom={dir}
                variants={{
                  enter: (d: number) => ({ x: d * 36, opacity: 0 }),
                  center: { x: 0, opacity: 1 },
                  exit: (d: number) => ({ x: -d * 36, opacity: 0 }),
                }}
                initial="enter"
                animate="center"
                exit="exit"
                transition={{ duration: 0.34, ease: EASE }}
                className="grid grid-cols-7 gap-y-1.5 pb-2"
              >
                {cells.map((d, i) => {
                  if (!d) return <div key={i} className="h-[54px]" />;
                  const k = dateKey(d);
                  const info = predicts ? dayInfo(d, cycles, fc, today) : null;
                  const sel = diffDays(d, selected) === 0;
                  const isToday = diffDays(d, today) === 0;
                  const isStart = starts.has(k);
                  const phase = info?.phase;
                  const projected = !!info && !info.recorded;
                  return (
                    <button
                      key={i}
                      onClick={() => setSelected(d)}
                      aria-label={`${fmtWeekday(d)} ${fmtDM(d)}${phase ? `, ${PHASE_LABEL[phase]}` : ""}`}
                      aria-pressed={sel}
                      className="group relative mx-auto h-[54px] w-[calc(100%-4px)] rounded-[18px] transition-transform active:scale-[0.94]"
                    >
                      {/* the tinted day itself */}
                      <span
                        className="absolute inset-0 rounded-[18px] transition-opacity"
                        style={
                          phase
                            ? isStart
                              ? { background: PV[phase].hero }
                              : projected
                                ? { border: `1.5px dashed color-mix(in oklab, ${PV[phase].dye} 70%, transparent)`, background: tint(phase, 6) }
                                : { background: tint(phase, 22) }
                            : isStart
                              ? { background: PV.menstrual.hero }
                              : undefined
                        }
                      />
                      {sel && <motion.span layoutId="cal-sel" transition={SPRING} className="absolute inset-0 rounded-[18px] bg-ink shadow-[0_6px_16px_-6px_rgb(0_0_0/0.45)]" />}
                      {isToday && !sel && <span className="absolute inset-0 rounded-[18px] ring-2 ring-ink" />}
                      <span
                        className={cn(
                          "tnum relative flex h-full items-center justify-center text-[17px]",
                          sel ? "font-semibold text-on-ink" : isStart ? "font-semibold text-[#fffbf4]" : isToday ? "font-bold" : "font-medium",
                        )}
                        style={!sel && !isStart && phase ? { color: PV[phase].ink } : undefined}
                      >
                        {d.getDate()}
                      </span>
                      {(symDays.has(k) || planDays.has(k)) && (
                        <span className="absolute inset-x-0 bottom-[7px] flex justify-center gap-[3px]">
                          {symDays.has(k) && <span className={cn("size-[5px] rounded-full", sel || isStart ? "bg-[#fffbf4]" : "bg-ink")} />}
                          {planDays.has(k) && <span className={cn("size-[5px] rounded-full border", sel || isStart ? "border-[#fffbf4]" : "border-ink")} />}
                        </span>
                      )}
                    </button>
                  );
                })}
              </motion.div>
            </AnimatePresence>
            </AutoHeight>
          </motion.div>

          {predicts && (
            <div className="mt-3 border-t border-line px-2 pt-4">
              <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-[13px] text-ink-2">
                {PHASES.map((k) => (
                  <span key={k} className="flex items-center gap-1.5">
                    <Dot color={PV[k].dye} /> {PHASE_LABEL[k]}
                  </span>
                ))}
              </div>
              <p className="mt-2.5 flex items-center gap-2 text-[12.5px] leading-snug text-ink-2">
                <Dot color="var(--ink-2)" dashed size={11} /> Dashed days are projections from the last recorded start, not confirmed phases.
              </p>
            </div>
          )}
        </section>

        <DayPanel date={selected} />
      </div>
    </Screen>
  );
}

function DayPanel({ date }: { date: Date }) {
  const today = useToday();
  const fc = useForecast();
  const mode = useStore((s) => s.settings.mode);
  const cycles = useStore((s) => s.cycles);
  const symptoms = useStore((s) => s.symptoms);
  const reminders = useStore((s) => s.reminders);
  const addCycle = useStore((s) => s.addCycle);
  const removeCycle = useStore((s) => s.removeCycle);
  const restoreCycle = useStore((s) => s.restoreCycle);
  const openLog = useNav((s) => s.openLog);
  const show = useToast((s) => s.show);
  const [moving, setMoving] = useState(false);

  const k = dateKey(date);
  const info = mode === "predicting" ? dayInfo(date, cycles, fc, today) : null;
  const entry = cycles.find((c) => c.start === k);
  const future = diffDays(date, today) > 0;
  const syms = symptoms.filter((s) => s.date === k);
  const plans = reminders.filter((r) => r.date === k);
  const moon = moonOn(date);
  const hijri = hijriOn(date);

  return (
    <section>
      <AutoHeight>
        <AnimatePresence mode="wait" initial={false}>
          <motion.div
            key={k}
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.22, ease: EASE }}
            className="rounded-[32px] bg-card p-6 shadow-card"
          >
            <div className="flex items-start justify-between gap-3">
              <div>
                <div className="text-[14px] font-medium text-ink-2">{fmtWeekday(date)}{diffDays(date, today) === 0 ? " · Today" : ""}</div>
                <div className="display tnum text-[30px] font-medium leading-tight">{date.getDate()} {MONTHS[date.getMonth()]}</div>
              </div>
              {entry ? <Badge tone="phase">Recorded start</Badge> : info?.projectedStart ? <Badge>Projected start</Badge> : null}
            </div>

            <div className="mt-4 space-y-2.5 text-[15px]">
              {info ? (
                <div className="flex items-center gap-2.5">
                  <span className="size-3 rounded-[4px]" style={info.recorded ? { background: PV[info.phase].dye } : { border: `1.5px dashed ${PV[info.phase].dye}` }} />
                  <span className="font-semibold" style={{ color: PV[info.phase].ink }}>{PHASE_LABEL[info.phase]}</span>
                  <span className="text-ink-2">day {info.cycleDay} of {info.cycleLength} · {info.recorded ? "recorded cycle" : "projected"}</span>
                </div>
              ) : (
                mode === "predicting" && <p className="text-ink-2">This day falls before the first recorded period, so Elara cannot say which phase it was in.</p>
              )}
              <div className="flex items-center gap-2.5 text-ink-2">
                <MoonGlyph solid fraction={moon.fraction} size={16} className="shrink-0" />
                {moon.name} · {hijri.text}
              </div>
            </div>

            {(syms.length > 0 || plans.length > 0 || !future) && (
              <div className="mt-5 border-t border-line pt-5">
                <Overline className="mb-2.5">{future ? "Planned" : "Reported that day"}</Overline>
                {syms.length === 0 && plans.length === 0 && (
                  <p className="text-[15px] text-ink-2">{future ? "Nothing planned yet." : "Nothing recorded."}</p>
                )}
                <ul className="space-y-2">
                  {syms.map((s) => (
                    <li key={s.id} className="flex items-center gap-2.5 text-[15.5px]">
                      <Icon name="bandage" size={18} className="text-ink-2" />
                      {symptomLabel(s.kind)}
                      <span className="text-ink-2">· {severityLabel(s.kind, s.severity).toLowerCase()}</span>
                    </li>
                  ))}
                  {plans.map((r) => (
                    <li key={r.id} className="flex items-center gap-2.5 text-[15.5px]">
                      <Icon name="notes" size={18} className="text-ink-2" />
                      <span className={r.done ? "text-ink-3 line-through" : ""}>{r.title}</span>
                    </li>
                  ))}
                </ul>
              </div>
            )}

            <div className="mt-6 flex flex-wrap gap-2">
              {entry ? (
                <>
                  <Button size="sm" variant="secondary" icon="edit" onClick={() => setMoving(true)}>Move date</Button>
                  <Button
                    size="sm"
                    variant="danger"
                    icon="trash"
                    onClick={() => {
                      const gone = removeCycle(entry.id);
                      if (gone) show("Start removed. Prediction recalculated.", { label: "Undo", run: () => restoreCycle(gone) });
                    }}
                  >
                    Remove
                  </Button>
                </>
              ) : (
                !future && (
                  <Button
                    size="sm"
                    variant="secondary"
                    icon="drop"
                    onClick={() => {
                      const err = addCycle(k);
                      show(err ?? "Period start recorded");
                    }}
                  >
                    Period started here
                  </Button>
                )
              )}
              {!future && <Button size="sm" variant="secondary" icon="bandage" onClick={() => openLog("symptom", k)}>Symptom</Button>}
              <Button size="sm" variant="secondary" icon="notes" onClick={() => openLog("plan", future ? k : undefined)}>Plan</Button>
            </div>
          </motion.div>
        </AnimatePresence>
      </AutoHeight>
      {entry && <MoveSheet open={moving} onClose={() => setMoving(false)} id={entry.id} from={entry.start} />}
    </section>
  );
}

function MoveSheet({ open, onClose, id, from }: { open: boolean; onClose: () => void; id: string; from: string }) {
  const move = useStore((s) => s.moveCycle);
  const show = useToast((s) => s.show);
  const [date, setDate] = useState(from);
  const [error, setError] = useState<string | null>(null);
  return (
    <Sheet open={open} onClose={onClose} title="Move this start" subtitle="The estimate is recalculated from what remains.">
      <div className="space-y-6">
        <DatePicker value={date} onChange={(d) => { setDate(d); setError(null); }} direction="past" />
        {error && <p role="alert" className="rounded-2xl bg-danger/10 px-4 py-3 text-[14.5px] text-danger">{error}</p>}
        <Button
          full
          variant="phase"
          onClick={() => {
            const err = move(id, date);
            if (err) return setError(err);
            show(`Moved to ${fmtDM(parseKey(date))}`);
            onClose();
          }}
        >
          Move to {fmtDM(parseKey(date))}
        </Button>
      </div>
    </Sheet>
  );
}
