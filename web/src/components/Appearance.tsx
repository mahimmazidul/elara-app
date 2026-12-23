import { useState } from "react";
import { screens, type ScreenDef } from "../assets";
import { Phone } from "./Phone";
import { Reveal } from "./ui";

const TABS: { label: string; def: ScreenDef }[] = [
  { label: "Today", def: screens.today },
  { label: "Guidance", def: screens.guidance },
  { label: "Calendar", def: screens.calendar },
  { label: "Settings", def: screens.settings },
];

const defs = TABS.map((t) => t.def);

export function Appearance() {
  const [i, setI] = useState(0);

  return (
    <section aria-labelledby="look-title" className="py-24 sm:py-32">
      <div className="wrap grid items-center gap-14 lg:grid-cols-[0.78fr_1fr] lg:gap-16">
        <div>
          <Reveal>
            <p className="eyebrow">A look</p>
            <h2 id="look-title" className="display mt-4 text-[clamp(2.1rem,4.4vw,3.4rem)]">
              Light, and dark. <em>Both drawn properly.</em>
            </h2>
            <p className="prose-quiet mt-5 max-w-[30rem]">
              The same screens, set for a bright room or a dark one. Every image on this page is a
              real render of the running app over a fixed, fictional dataset — the screenshots
              captured from the compiled APK on an emulator are in the repository.
            </p>
          </Reveal>

          <Reveal delay={100} className="mt-8">
            <div role="group" aria-label="Choose a screen" className="flex flex-wrap gap-2">
              {TABS.map((t, idx) => (
                <button
                  key={t.label}
                  type="button"
                  aria-pressed={i === idx}
                  onClick={() => setI(idx)}
                  className={`rounded-full border px-4 py-2 text-[0.92rem] font-medium transition-[background-color,border-color,color,transform] duration-500 ease-out-soft active:scale-95 ${
                    i === idx
                      ? "border-ink bg-ink text-paper"
                      : "border-rule text-ink-2 hover:border-ink-2"
                  }`}
                >
                  {t.label}
                </button>
              ))}
            </div>
          </Reveal>
        </div>

        <Reveal
          delay={120}
          className="flex flex-col items-center gap-10 sm:flex-row sm:items-start sm:justify-center sm:gap-8"
        >
          <figure className="m-0 flex flex-col items-center">
            <Phone screens={defs} index={i} mode="light" className="phone-pair" />
            <figcaption className="mt-5 text-[0.82rem] font-semibold uppercase tracking-[0.12em] text-muted">
              Light
            </figcaption>
          </figure>
          <figure className="m-0 flex flex-col items-center sm:mt-16">
            <Phone screens={defs} index={i} mode="dark" className="phone-pair" />
            <figcaption className="mt-5 text-[0.82rem] font-semibold uppercase tracking-[0.12em] text-muted">
              Dark
            </figcaption>
          </figure>
        </Reveal>
      </div>
    </section>
  );
}
