// Forms shared by the Log sheet, the calendar's day panel and the list pages.
// Each takes `onDone` so the caller decides what closing means.

import { useState } from "react";
import { addDays, dateKey, fmtDM, parseKey, startOfDay } from "@/domain/dates";
import {
  REMINDER_KINDS, SYMPTOMS, type Reminder, type ReminderKind, type Symptom, type SymptomKind,
} from "@/domain/types";
import { useToday } from "@/store/hooks";
import { useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Button, Chip, Field, Segmented, TextInput } from "@/ui/primitives";
import { cn } from "@/utils/cn";

/** Quick chips for nearby days, plus the system date picker for anything else. */
export function DatePicker({
  value, onChange, direction,
}: { value: string; onChange: (k: string) => void; direction: "past" | "future" }) {
  const today = useToday();
  const quick = direction === "past"
    ? [["Today", 0], ["Yesterday", -1], ["2 days ago", -2]] as const
    : [["Today", 0], ["Tomorrow", 1], ["In 3 days", 3]] as const;
  const keys = quick.map(([, n]) => dateKey(addDays(today, n)));
  const custom = !keys.includes(value);
  return (
    <div className="flex flex-wrap gap-2">
      {quick.map(([label], i) => (
        <Chip key={label} selected={value === keys[i]} onClick={() => onChange(keys[i])}>{label}</Chip>
      ))}
      <label className={cn("relative inline-flex h-11 cursor-pointer items-center rounded-full px-4 text-[15px] font-medium transition-colors", custom ? "bg-ink text-on-ink" : "bg-card ring-1 ring-line-strong")}>
        {custom ? fmtDM(parseKey(value)) : "Pick a date"}
        <input
          type="date"
          value={value}
          max={direction === "past" ? dateKey(startOfDay(new Date())) : undefined}
          min={direction === "future" ? dateKey(startOfDay(new Date())) : undefined}
          onClick={(e) => (e.currentTarget as HTMLInputElement).showPicker?.()}
          onChange={(e) => e.target.value && onChange(e.target.value)}
          className="absolute inset-0 cursor-pointer opacity-0"
          aria-label="Pick a date"
        />
      </label>
    </div>
  );
}

export function PeriodForm({ defaultDate, onDone }: { defaultDate?: string; onDone: () => void }) {
  const today = useToday();
  const addCycle = useStore((s) => s.addCycle);
  const show = useToast((s) => s.show);
  const [date, setDate] = useState(defaultDate ?? dateKey(today));
  const [error, setError] = useState<string | null>(null);
  return (
    <div className="space-y-6">
      <Field group label="The day it began" hint="One date is enough for a first estimate. More recorded starts make it steadier.">
        <DatePicker value={date} onChange={(k) => { setDate(k); setError(null); }} direction="past" />
      </Field>
      {error && <p role="alert" className="rounded-2xl bg-danger/10 px-4 py-3 text-[14.5px] text-danger">{error}</p>}
      <Button
        full
        variant="phase"
        onClick={() => {
          const err = addCycle(date);
          if (err) return setError(err);
          show("Period start recorded");
          onDone();
        }}
      >
        Record the start
      </Button>
    </div>
  );
}

export function SymptomForm({ initial, defaultDate, onDone }: { initial?: Symptom; defaultDate?: string; onDone: () => void }) {
  const today = useToday();
  const save = useStore((s) => s.saveSymptom);
  const remove = useStore((s) => s.removeSymptom);
  const restore = useStore((s) => s.restoreSymptom);
  const show = useToast((s) => s.show);
  const [kind, setKind] = useState<SymptomKind>(initial?.kind ?? "cramps");
  const [severity, setSeverity] = useState<1 | 2 | 3>(initial?.severity ?? 2);
  const [date, setDate] = useState(initial?.date ?? defaultDate ?? dateKey(today));
  const [note, setNote] = useState(initial?.note ?? "");
  const bleed = kind === "bleeding";
  return (
    <div className="space-y-6">
      <Field group label="What she felt">
        <div className="flex flex-wrap gap-2">
          {SYMPTOMS.map((s) => (
            <Chip key={s.kind} selected={kind === s.kind} onClick={() => setKind(s.kind)}>{s.label}</Chip>
          ))}
        </div>
      </Field>
      <Field group label={bleed ? "How heavy" : "How strong"}>
        <Segmented
          value={String(severity) as "1" | "2" | "3"}
          onChange={(v) => setSeverity(Number(v) as 1 | 2 | 3)}
          options={[
            { value: "1", label: bleed ? "Light" : "Mild" },
            { value: "2", label: "Moderate" },
            { value: "3", label: bleed ? "Heavy" : "Severe" },
          ]}
        />
      </Field>
      <Field group label="When">
        <DatePicker value={date} onChange={setDate} direction="past" />
      </Field>
      <Field label="A note, if useful">
        <TextInput value={note} onChange={(e) => setNote(e.target.value)} placeholder="Slept badly, worse in the evening" maxLength={140} />
      </Field>
      <div className="flex gap-3">
        {initial && (
          <Button
            variant="danger"
            onClick={() => {
              const gone = remove(initial.id);
              onDone();
              if (gone) show("Symptom removed", { label: "Undo", run: () => restore(gone) });
            }}
          >
            Remove
          </Button>
        )}
        <Button
          full
          variant="phase"
          onClick={() => {
            save({ id: initial?.id, date, kind, severity, note: note.trim() || undefined });
            show(initial ? "Symptom updated" : "Symptom recorded");
            onDone();
          }}
        >
          {initial ? "Save changes" : "Record it"}
        </Button>
      </div>
    </div>
  );
}

export function PlanForm({ initial, defaultDate, onDone }: { initial?: Reminder; defaultDate?: string; onDone: () => void }) {
  const today = useToday();
  const save = useStore((s) => s.saveReminder);
  const remove = useStore((s) => s.removeReminder);
  const restore = useStore((s) => s.restoreReminder);
  const show = useToast((s) => s.show);
  const [title, setTitle] = useState(initial?.title ?? "");
  const [kind, setKind] = useState<ReminderKind>(initial?.kind ?? "supplies");
  const [date, setDate] = useState(initial?.date ?? defaultDate ?? dateKey(today));
  return (
    <div className="space-y-6">
      <Field label="What to remember" hint="Reminder text stays off the lock screen unless you choose otherwise in Notifications.">
        <TextInput value={title} onChange={(e) => setTitle(e.target.value)} placeholder="Restock pads, fill the hot water bag" maxLength={90} autoFocus={!initial} />
      </Field>
      <Field group label="Kind">
        <div className="flex flex-wrap gap-2">
          {REMINDER_KINDS.map((k) => (
            <Chip key={k.key} selected={kind === k.key} onClick={() => setKind(k.key)}>{k.label}</Chip>
          ))}
        </div>
      </Field>
      <Field group label="On">
        <DatePicker value={date} onChange={setDate} direction="future" />
      </Field>
      <div className="flex gap-3">
        {initial && (
          <Button
            variant="danger"
            onClick={() => {
              const gone = remove(initial.id);
              onDone();
              if (gone) show("Plan removed", { label: "Undo", run: () => restore(gone) });
            }}
          >
            Remove
          </Button>
        )}
        <Button
          full
          variant="phase"
          disabled={!title.trim()}
          onClick={() => {
            save({ id: initial?.id, title: title.trim(), kind, date, done: initial?.done });
            show(initial ? "Plan updated" : "Plan saved");
            onDone();
          }}
        >
          {initial ? "Save changes" : "Save the plan"}
        </Button>
      </div>
    </div>
  );
}
