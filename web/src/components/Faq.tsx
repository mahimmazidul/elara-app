import { useId, useState } from "react";
import { FAQS } from "../data/content";
import { Reveal } from "./ui";

export function Faq() {
  const [open, setOpen] = useState<number | null>(0);
  const uid = useId();

  return (
    <section id="questions" aria-labelledby="faq-title" className="border-t border-rule py-24 sm:py-32">
      <div className="wrap grid gap-12 lg:grid-cols-[0.8fr_1.2fr] lg:gap-20">
        <Reveal>
          <p className="eyebrow">Questions</p>
          <h2 id="faq-title" className="display mt-4 text-[clamp(2.1rem,4.4vw,3.4rem)] lg:sticky lg:top-28">
            Asked, and <em>answered plainly.</em>
          </h2>
        </Reveal>

        <div className="border-t border-rule">
          {FAQS.map((item, i) => {
            const isOpen = open === i;
            return (
              <Reveal key={item.q} delay={Math.min(i, 4) * 40} className="border-b border-rule">
                <h3 className="m-0">
                  <button
                    type="button"
                    id={`${uid}-q-${i}`}
                    aria-expanded={isOpen}
                    aria-controls={`${uid}-a-${i}`}
                    onClick={() => setOpen(isOpen ? null : i)}
                    className="group flex w-full items-center justify-between gap-6 py-6 text-left"
                  >
                    <span className="display text-[clamp(1.2rem,2vw,1.5rem)] font-medium leading-snug tracking-[-0.01em] transition-colors duration-300 group-hover:text-accent-ink">
                      {item.q}
                    </span>
                    <span
                      aria-hidden="true"
                      className="acc-icon relative size-9 shrink-0 rounded-full border border-rule text-ink transition-colors duration-300 group-hover:border-ink-2"
                    >
                      <span />
                      <span />
                    </span>
                  </button>
                </h3>
                <div
                  id={`${uid}-a-${i}`}
                  role="region"
                  aria-labelledby={`${uid}-q-${i}`}
                  className="acc-panel"
                  data-open={isOpen}
                  inert={!isOpen}
                >
                  <div>
                    <p className="prose-quiet max-w-[38rem] pb-7 pr-12">{item.a}</p>
                  </div>
                </div>
              </Reveal>
            );
          })}
        </div>
      </div>
    </section>
  );
}
