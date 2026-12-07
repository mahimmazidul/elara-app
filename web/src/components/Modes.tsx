import { useId, useState, type KeyboardEvent } from "react";
import { screens, type ScreenDef } from "../assets";
import { MODES } from "../data/content";
import { Phone } from "./Phone";
import { Reveal } from "./ui";

const modeScreens: ScreenDef[] = MODES.map((m) => screens[m.screen]);

export function Modes() {
  const [i, setI] = useState(0);
  const uid = useId();

  const onKey = (e: KeyboardEvent<HTMLDivElement>) => {
    const dir = e.key === "ArrowRight" ? 1 : e.key === "ArrowLeft" ? -1 : 0;
    if (!dir) return;
    e.preventDefault();
    const next = (i + dir + MODES.length) % MODES.length;
    setI(next);
    document.getElementById(`${uid}-tab-${next}`)?.focus();
  };

  return (
    <section id="modes" aria-labelledby="modes-title" className="border-t border-rule py-24 sm:py-32">
      <div className="wrap grid items-center gap-14 lg:grid-cols-[0.8fr_1fr] lg:gap-20">
        <Reveal className="flex justify-center lg:order-first">
          <Phone screens={modeScreens} index={i} className="phone-mode" />
        </Reveal>

        <div>
          <Reveal>
            <p className="eyebrow">When a prediction is not the answer</p>
            <h2 id="modes-title" className="display mt-4 text-[clamp(2.1rem,4.4vw,3.4rem)]">
              Prediction switched off is a state, <em>not an error.</em>
            </h2>
            <p className="prose-quiet mt-5 max-w-[34rem]">
              A calendar estimate assumes there is a cycle to estimate. On hormonal contraception
              there is not one. The same is true of a pregnancy, a loss, and the months after a
              birth. So Elara has three honest modes, and every recorded day stays whichever you
              choose.
            </p>
          </Reveal>

          <Reveal delay={100} className="mt-9">
            <div
              role="tablist"
              aria-label="Cycle mode"
              onKeyDown={onKey}
              className="seg max-w-[34rem]"
              style={{ gridTemplateColumns: `repeat(${MODES.length}, 1fr)`, ["--n" as string]: MODES.length, ["--i" as string]: i }}
            >
              <span className="seg-thumb" aria-hidden="true" />
              {MODES.map((m, idx) => (
                <button
                  key={m.tab}
                  id={`${uid}-tab-${idx}`}
                  type="button"
                  role="tab"
                  aria-selected={i === idx}
                  aria-controls={`${uid}-panel-${idx}`}
                  tabIndex={i === idx ? 0 : -1}
                  onClick={() => setI(idx)}
                >
                  {m.tab}
                </button>
              ))}
            </div>

            {/* All panels share one grid cell, so the box is as tall as the tallest
                and nothing jumps when the tab changes. */}
            <div className="mt-8 grid max-w-[34rem]">
              {MODES.map((m, idx) => (
                <div
                  key={m.tab}
                  id={`${uid}-panel-${idx}`}
                  role="tabpanel"
                  aria-labelledby={`${uid}-tab-${idx}`}
                  aria-hidden={i !== idx}
                  className="col-start-1 row-start-1 transition-[opacity,transform] duration-700 ease-out-soft"
                  style={{
                    opacity: i === idx ? 1 : 0,
                    transform: i === idx ? "none" : "translateY(10px)",
                    pointerEvents: i === idx ? "auto" : "none",
                  }}
                >
                  <h3 className="display text-[1.6rem] leading-tight">{m.title}</h3>
                  <p className="prose-quiet mt-3">{m.body}</p>
                </div>
              ))}
            </div>
          </Reveal>
        </div>
      </div>
    </section>
  );
}
