// Health information: background reading, kept apart from Today on purpose.
// Nothing here is chosen because of a phase or a logged symptom; the reader
// opens what is relevant. Every topic names its sources and the month checked.

import medicalData from "@/content/medical.json";
import { useNav, type Route } from "@/store/nav";
import { Icon } from "@/ui/Icon";
import { Group, Overline, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

interface Topic {
  id: string;
  title: string;
  summary: string;
  sections: { heading: string; paragraphs: string[]; bullets: string[] }[];
  whenToSeekHelp: string[];
  urgentNote: string | null;
  sources: { label: string; url: string }[];
}
const topics = medicalData as Topic[];
const CHECKED = "November 2026";

export function HealthPage() {
  const push = useNav((s) => s.push);
  return (
    <Screen back title="Health information" subtitle="General information, not medical advice about you. Elara does not diagnose anything, and none of this is chosen from your cycle data.">
      <div className="space-y-6">
        <Group>
          {topics.map((t) => (
            <Row
              key={t.id}
              title={t.title}
              subtitle={<span className="line-clamp-2">{t.summary}</span>}
              onClick={() => push({ name: "topic", id: t.id })}
            />
          ))}
        </Group>
        <p className="px-2 text-[13px] leading-snug text-ink-2">
          {topics.length} topics. Sources checked by hand in {CHECKED}. Elara makes no claim that a clinician has reviewed this text.
        </p>
      </div>
    </Screen>
  );
}

export function TopicPage({ route }: { route: Extract<Route, { name: "topic" }> }) {
  const t = topics.find((x) => x.id === route.id);
  if (!t) return <Screen back title="Not found"><p className="text-ink-2">That topic is no longer here.</p></Screen>;
  return (
    <Screen back title={t.title}>
      <div className="space-y-9">
        <p className="display text-[21px] leading-[1.35]">{t.summary}</p>

        {t.urgentNote && (
          <div className="flex gap-3.5 rounded-[24px] bg-danger/10 p-5 text-danger">
            <Icon name="warning" size={22} className="mt-0.5 shrink-0" />
            <p className="text-[15.5px] font-medium leading-snug">{t.urgentNote}</p>
          </div>
        )}

        {t.sections.map((s) => (
          <section key={s.heading}>
            <h2 className="display mb-3 text-[24px] font-medium leading-tight">{s.heading}</h2>
            <div className="space-y-3.5 text-[16.5px] leading-relaxed">
              {s.paragraphs.map((p, i) => <p key={i}>{p}</p>)}
            </div>
            {s.bullets.length > 0 && (
              <ul className="mt-4 space-y-2.5">
                {s.bullets.map((b) => (
                  <li key={b} className="flex gap-3 text-[16px] leading-snug">
                    <span className="mt-[9px] size-1.5 shrink-0 rounded-full bg-phase-ink" />
                    {b}
                  </li>
                ))}
              </ul>
            )}
          </section>
        ))}

        <section className="rounded-[28px] bg-card p-6 shadow-card ring-1 ring-warn/30">
          <div className="mb-4 flex items-center gap-2.5 text-warn">
            <Icon name="doctor" size={20} />
            <Overline className="text-warn">When to seek help</Overline>
          </div>
          <ul className="space-y-3.5">
            {t.whenToSeekHelp.map((w) => (
              <li key={w} className="flex gap-3 text-[16px] leading-snug">
                <span className="mt-[9px] size-1.5 shrink-0 rounded-full bg-warn" />
                {w}
              </li>
            ))}
          </ul>
        </section>

        <section>
          <Overline className="mb-3 px-1.5">Sources · checked {CHECKED}</Overline>
          <div className="overflow-hidden rounded-[28px] bg-card shadow-card">
            {t.sources.map((s, i) => (
              <a
                key={s.url}
                href={s.url}
                target="_blank"
                rel="noreferrer"
                className={`flex items-center gap-4 px-5 py-4 transition-colors active:bg-ink/[0.045] ${i ? "border-t border-line" : ""}`}
              >
                <div className="min-w-0 flex-1">
                  <div className="text-[16px] font-medium leading-snug">{s.label}</div>
                  <div className="truncate text-[12.5px] text-ink-3">{s.url}</div>
                </div>
                <Icon name="external" size={18} className="shrink-0 text-ink-3" />
              </a>
            ))}
          </div>
        </section>
      </div>
    </Screen>
  );
}
