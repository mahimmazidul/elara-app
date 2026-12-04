// Symptoms and care reminders: plain lists with an editor sheet behind each row.

import { useMemo, useState } from "react";
import { addDays, fmtLong, fmtRelative, parseKey } from "@/domain/dates";
import { REMINDER_KINDS, severityLabel, symptomLabel, type Reminder, type Symptom } from "@/domain/types";
import { useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Badge, Button, CheckCircle, EmptyState, Group, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";
import { Sheet } from "@/ui/Sheet";
import { PlanForm, SymptomForm } from "../log/forms";

export function SymptomsPage() {
  const today = useToday();
  const openLog = useNav((s) => s.openLog);
  const symptoms = useStore((s) => s.symptoms);
  const [editing, setEditing] = useState<Symptom | null>(null);

  const groups = useMemo(() => {
    const by = new Map<string, Symptom[]>();
    [...symptoms].sort((a, b) => b.date.localeCompare(a.date)).forEach((s) => by.set(s.date, [...(by.get(s.date) ?? []), s]));
    return [...by.entries()];
  }, [symptoms]);

  return (
    <Screen
      back
      title="Symptoms"
      subtitle="What she has reported. A symptom does one thing here: it lets a suggestion soften itself, because a reported headache is better evidence than an estimated phase."
      action={<Button size="sm" icon="plus" onClick={() => openLog("symptom")}>Add</Button>}
    >
      {groups.length === 0 ? (
        <div className="rounded-[28px] bg-card shadow-card">
          <EmptyState icon="bandage" title="Nothing recorded" message="Cramps, fatigue, a headache. Write it down when she mentions it." />
        </div>
      ) : (
        <div className="space-y-7">
          {groups.map(([date, rows]) => (
            <Group key={date} label={`${fmtRelative(parseKey(date), today)} · ${fmtLong(parseKey(date))}`}>
              {rows.map((s) => (
                <Row
                  key={s.id}
                  icon="bandage"
                  title={symptomLabel(s.kind)}
                  subtitle={`${severityLabel(s.kind, s.severity)}${s.note ? ` · ${s.note}` : ""}`}
                  onClick={() => setEditing(s)}
                />
              ))}
            </Group>
          ))}
        </div>
      )}
      <Sheet open={!!editing} onClose={() => setEditing(null)} title="Edit symptom">
        {editing && <SymptomForm key={editing.id} initial={editing} onDone={() => setEditing(null)} />}
      </Sheet>
    </Screen>
  );
}

export function RemindersPage() {
  const today = useToday();
  const openLog = useNav((s) => s.openLog);
  const reminders = useStore((s) => s.reminders);
  const toggle = useStore((s) => s.toggleReminder);
  const [editing, setEditing] = useState<Reminder | null>(null);

  const upcoming = reminders.filter((r) => !r.done && parseKey(r.date) >= addDays(today, 0)).sort((a, b) => a.date.localeCompare(b.date));
  const earlier = reminders.filter((r) => !upcoming.includes(r)).sort((a, b) => b.date.localeCompare(a.date));

  const row = (r: Reminder) => (
    <Row
      key={r.id}
      title={<span className={r.done ? "text-ink-3 line-through" : ""}>{r.title}</span>}
      subtitle={
        <span className="flex items-center gap-2">
          {fmtRelative(parseKey(r.date), today)}
          <Badge>{REMINDER_KINDS.find((k) => k.key === r.kind)?.label}</Badge>
        </span>
      }
      trailing={<CheckCircle checked={r.done} onChange={() => toggle(r.id)} label={`Mark ${r.title} done`} />}
      onClick={() => setEditing(r)}
    />
  );

  return (
    <Screen
      back
      title="Care reminders"
      subtitle="Supplies, an errand, an evening she would enjoy. Anything worth remembering."
      action={<Button size="sm" icon="plus" onClick={() => openLog("plan")}>Add</Button>}
    >
      {reminders.length === 0 ? (
        <div className="rounded-[28px] bg-card shadow-card">
          <EmptyState icon="notes" title="Nothing planned" message="Plans stay on this phone. Reminder text stays off the lock screen unless you choose otherwise." />
        </div>
      ) : (
        <div className="space-y-7">
          {upcoming.length > 0 && <Group label="Coming up">{upcoming.map(row)}</Group>}
          {earlier.length > 0 && <Group label="Earlier">{earlier.map(row)}</Group>}
        </div>
      )}
      <Sheet open={!!editing} onClose={() => setEditing(null)} title="Edit plan">
        {editing && <PlanForm key={editing.id} initial={editing} onDone={() => setEditing(null)} />}
      </Sheet>
    </Screen>
  );
}
