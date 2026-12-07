import { useRef, type KeyboardEvent } from "react";
import { phaseScreens } from "../assets";
import {
  downloadUrl,
  PHASES,
  PRIMARY_BUILD,
  RELEASE,
  REPO,
  type PhaseKey,
} from "../data/content";
import { usePhase } from "../lib/phase";
import { PhaseDial } from "./PhaseDial";
import { Phone } from "./Phone";
import { IconArrowUpRight, IconDownload, Reveal } from "./ui";

const heroScreens = PHASES.map((p) => phaseScreens[p.key]);

export function Hero() {
  const { phase, setPhase, picked } = usePhase();
  const index = PHASES.findIndex((p) => p.key === phase);
  const group = useRef<HTMLDivElement>(null);
  const current = PHASES[index];

  const onKey = (e: KeyboardEvent<HTMLDivElement>) => {
    const dir = e.key === "ArrowRight" || e.key === "ArrowDown" ? 1 : e.key === "ArrowLeft" || e.key === "ArrowUp" ? -1 : 0;
    if (!dir) return;
    e.preventDefault();
    const next = PHASES[(index + dir + PHASES.length) % PHASES.length].key as PhaseKey;
    setPhase(next);
    group.current?.querySelector<HTMLButtonElement>(`[data-key="${next}"]`)?.focus();
  };

  return (
    <section id="top" className="relative overflow-x-clip pb-20 pt-28 sm:pt-32 lg:pb-28 lg:pt-36">
      <div className="wrap grid items-center gap-16 lg:grid-cols-[1.08fr_0.92fr] lg:gap-10">
        {/* Copy */}
        <div className="relative z-10">
          <Reveal>
            <p className="eyebrow">Android · works offline · free</p>
          </Reveal>

          <Reveal delay={80}>
            <h1 className="display mt-5 text-[clamp(2.7rem,6.2vw,5rem)]">
              Cycle awareness for the person who <em>cares.</em>
            </h1>
          </Reveal>

          <Reveal delay={170}>
            <p className="prose-quiet mt-6 max-w-[34rem] text-[1.12rem]">
              Elara helps you remember, notice, prepare and ask — without guessing. It says what it
              knows, how sure it is, and turns the rest into something you can actually do.
            </p>
          </Reveal>

          <Reveal delay={250} className="mt-9 flex flex-wrap items-center gap-3">
            <a href={downloadUrl(PRIMARY_BUILD.file)} className="btn btn-primary">
              <IconDownload />
              Download for Android
            </a>
            <a href={REPO} className="btn btn-ghost" target="_blank" rel="noreferrer">
              Read the source
              <IconArrowUpRight />
            </a>
          </Reveal>

          <Reveal delay={310}>
            <p className="mt-4 text-[0.88rem] tabular-nums text-muted">
              Version {RELEASE.version} · Android {RELEASE.minAndroid}+ · {PRIMARY_BUILD.size} ·
              collects nothing
            </p>
          </Reveal>

          {/* Phase switcher */}
          <Reveal delay={380} className="mt-12 max-w-[34rem] border-t border-rule pt-6">
            <p id="phase-label" className="text-[0.82rem] font-semibold uppercase tracking-[0.12em] text-muted">
              The app has four palettes. Try them.
            </p>
            <div
              ref={group}
              role="radiogroup"
              aria-labelledby="phase-label"
              onKeyDown={onKey}
              className="mt-3 flex flex-wrap gap-2"
            >
              {PHASES.map((p) => {
                const on = p.key === phase;
                return (
                  <button
                    key={p.key}
                    type="button"
                    role="radio"
                    aria-checked={on}
                    tabIndex={on ? 0 : -1}
                    data-key={p.key}
                    onClick={() => setPhase(p.key)}
                    className={`group flex items-center gap-2.5 rounded-full border py-2 pl-2.5 pr-4 text-[0.92rem] font-medium transition-[border-color,background-color,color,transform] duration-500 ease-out-soft active:scale-95 ${
                      on
                        ? "border-accent bg-accent-soft text-ink"
                        : "border-rule text-ink-2 hover:border-ink-2"
                    }`}
                  >
                    <span
                      aria-hidden="true"
                      className="size-3.5 rounded-full transition-transform duration-500 ease-out-soft group-hover:scale-110"
                      style={{
                        background: p.fill,
                        transform: on ? "scale(1.15)" : undefined,
                        boxShadow: on ? `0 0 0 3px color-mix(in oklab, ${p.fill} 28%, transparent)` : undefined,
                      }}
                    />
                    {p.label}
                  </button>
                );
              })}
            </div>
            <p className="mt-3 text-[0.84rem] leading-relaxed text-muted">
              {picked
                ? "A visual sample only."
                : `Today's date picked ${current.label.toLowerCase()} to start with.`}{" "}
              Nothing here reads anyone's cycle or makes a prediction.
            </p>
          </Reveal>
        </div>

        {/* Phone on the dial */}
        <Reveal
          delay={150}
          className="relative mx-auto grid place-items-center py-6 lg:mr-2 lg:justify-self-end lg:py-0"
        >
          <div
            aria-hidden="true"
            className="pointer-events-none absolute left-1/2 top-1/2 w-[42rem] max-w-none -translate-x-1/2 -translate-y-1/2"
          >
            <PhaseDial phase={phase} className="block h-auto w-full" />
          </div>
          <div className="relative">
            <Phone screens={heroScreens} index={index} eager className="phone-hero" />
            <p className="mt-6 text-center text-[0.82rem] text-muted" aria-live="polite">
              Today, {current.label.toLowerCase()} sample · fictional data
            </p>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
