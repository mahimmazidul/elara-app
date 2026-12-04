import { PHASES, PHASE_LABEL, type PhaseKey } from "@/domain/types";
import { useStore } from "@/store/useStore";
import { useToast } from "@/store/nav";
import { Disclosure, Group, Overline, Row, Segmented } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

function Mark({ size = 84 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 64 64" aria-hidden>
      <rect width="64" height="64" rx="16" fill="#38202f" />
      <path d="M38 14a19 19 0 1 0 12 30A15 15 0 0 1 38 14z" fill="#fbf3e6" />
      <circle cx="47" cy="20" r="4.5" fill="#d4956a" />
    </svg>
  );
}

export default function AboutPage() {
  const sample = useStore((s) => s.sample);
  const loadSample = useStore((s) => s.loadSample);
  const show = useToast((s) => s.show);

  return (
    <Screen back title="About">
      <div className="space-y-9">
        <section className="flex flex-col items-center text-center">
          <div className="rounded-[22px] shadow-lift"><Mark /></div>
          <h2 className="display mt-5 text-[34px] font-medium leading-none">Elara</h2>
          <p className="tnum mt-2 text-[14px] text-ink-2">Version 2.4.5 · web prototype</p>
          <p className="mt-4 max-w-[30ch] text-[16.5px] leading-snug text-ink-2">An offline cycle companion. Nothing leaves this phone.</p>
        </section>

        <Group>
          <Row title="Licence" value="AGPL-3.0" />
          <Row title="Prediction engine" value="elara-core" />
          <Row title="Typefaces" value="Hind Siliguri · Newsreader" />
          <Row title="Source code" subtitle="github.com/mahimmazidul/elara-app" onClick={() => window.open("https://github.com/mahimmazidul/elara-app", "_blank", "noopener")} />
        </Group>

        <p className="px-2 text-[14px] leading-relaxed text-ink-2">
          Elara is not a medical device and not a contraceptive. Predictions are calendar estimates built from the dates you log, and where contraception or a diagnosis is the question it points you to a clinician.
        </p>

        <section className="rounded-[28px] border border-dashed border-line-strong p-6">
          <Disclosure title="The name">
            Elara is a mortal woman in Greek myth, who carried her child hidden beneath the earth. The classical material says nothing about the moon or the body; a moon of Jupiter carries her name. Here it is a modern, open reading of one thing the two share: something carried quietly, for a long time, by someone else. The moon in the interface is a motif for that rhythm, not a claim about the myth.
          </Disclosure>
        </section>

        <section>
          <Overline className="mb-2 px-1.5">Prototype tools</Overline>
          <p className="mb-4 px-1.5 text-[14px] leading-snug text-ink-2">
            Jump the sample household to another phase to see each theme. {sample ? "Dates stay anchored to today." : "This replaces your own data with the sample."}
          </p>
          <Segmented<PhaseKey>
            value={sample?.phase ?? "ovulatory"}
            onChange={(p) => { loadSample(p); show(`Sample: ${PHASE_LABEL[p]}`); }}
            options={PHASES.map((p) => ({ value: p, label: PHASE_LABEL[p].slice(0, 5) === "Menst" ? "Menses" : PHASE_LABEL[p] }))}
          />
        </section>
      </div>
    </Screen>
  );
}
