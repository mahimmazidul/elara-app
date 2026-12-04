import { addDays, diffDays, fmtRelative, parseKey } from "@/domain/dates";
import { severityLabel, symptomLabel } from "@/domain/types";
import { useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Button, CheckCircle, EmptyState, Group, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

export default function NotesPage() {
  const today = useToday();
  const push = useNav((s) => s.push);
  const openLog = useNav((s) => s.openLog);
  const symptoms = useStore((s) => s.symptoms);
  const reminders = useStore((s) => s.reminders);
  const toggle = useStore((s) => s.toggleReminder);

  const recent = symptoms
    .filter((s) => diffDays(today, parseKey(s.date)) >= 0 && diffDays(today, parseKey(s.date)) <= 7)
    .sort((a, b) => b.date.localeCompare(a.date));
  const upcoming = reminders
    .filter((r) => parseKey(r.date) <= addDays(today, 14) && (!r.done || parseKey(r.date) >= today))
    .sort((a, b) => a.date.localeCompare(b.date));

  return (
    <Screen back title="Notes" subtitle="What she has reported this week, and what is planned.">
      <div className="space-y-9">
        {recent.length ? (
          <Group label="Reported">
            {recent.map((s) => (
              <Row
                key={s.id}
                icon="bandage"
                title={symptomLabel(s.kind)}
                subtitle={`${fmtRelative(parseKey(s.date), today)} · ${severityLabel(s.kind, s.severity)}${s.note ? ` · ${s.note}` : ""}`}
              />
            ))}
            <Row title="All symptoms" onClick={() => push({ name: "symptoms" })} />
          </Group>
        ) : (
          <div className="rounded-[28px] bg-card shadow-card">
            <EmptyState icon="bandage" title="Nothing reported" message="When she mentions how she feels, write it down. It lets today’s suggestions soften themselves." action={<Button size="sm" variant="secondary" onClick={() => openLog("symptom")}>Record a symptom</Button>} />
          </div>
        )}

        {upcoming.length ? (
          <Group label="Planned">
            {upcoming.map((r) => (
              <Row
                key={r.id}
                title={<span className={r.done ? "text-ink-3 line-through" : ""}>{r.title}</span>}
                subtitle={fmtRelative(parseKey(r.date), today)}
                trailing={<CheckCircle checked={r.done} onChange={() => toggle(r.id)} label={`Mark ${r.title} done`} />}
              />
            ))}
            <Row title="All reminders" onClick={() => push({ name: "reminders" })} />
          </Group>
        ) : (
          <div className="rounded-[28px] bg-card shadow-card">
            <EmptyState icon="notes" title="Nothing planned" message="Supplies, an errand, an evening she would enjoy. Anything worth remembering." action={<Button size="sm" variant="secondary" onClick={() => openLog("plan")}>Plan something</Button>} />
          </div>
        )}

        <div className="flex gap-3">
          <Button full variant="secondary" icon="bandage" onClick={() => openLog("symptom")}>Symptom</Button>
          <Button full variant="secondary" icon="notes" onClick={() => openLog("plan")}>Plan</Button>
        </div>
      </div>
    </Screen>
  );
}
