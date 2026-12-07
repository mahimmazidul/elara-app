import { LEDGER, REPO } from "../data/content";
import { Crescent, Reveal } from "./ui";

/** The one inverted band on the page, in the app icon's brown. */
export function Privacy() {
  return (
    <section
      id="privacy"
      aria-labelledby="privacy-title"
      className="relative overflow-hidden border-y border-[var(--band-rule)] bg-band py-24 text-on-band sm:py-32"
    >
      <Reveal className="pointer-events-none absolute -right-24 -top-20 w-[30rem] text-on-band sm:-right-10 sm:w-[38rem]">
        <Crescent className="block w-full" bodyOpacity={0.07} />
      </Reveal>

      <div className="wrap relative">
        <Reveal className="max-w-[46rem]">
          <p className="text-xs font-semibold uppercase tracking-[0.14em] text-gold">Privacy</p>
          <h2 id="privacy-title" className="display mt-4 text-[clamp(2.2rem,5vw,4rem)]">
            Two kinds of request. <em>That is all.</em>
          </h2>
          <p className="mt-5 max-w-[36rem] text-on-band-2">
            One cycle history, on one phone, in the app's own sandbox. What this page says about
            storage is exactly what the code does — and you can read the code.
          </p>
        </Reveal>

        <dl className="mt-14 border-t border-[var(--band-rule)]">
          {LEDGER.map((row, i) => (
            <Reveal
              key={row.label}
              delay={i * 60}
              className="grid gap-2 border-b border-[var(--band-rule)] py-7 md:grid-cols-[14rem_1fr] md:gap-10"
            >
              <dt className="pt-1 text-[0.78rem] font-semibold uppercase tracking-[0.13em] text-gold">
                {row.label}
              </dt>
              <dd className="display m-0 max-w-[40rem] text-[clamp(1.2rem,2vw,1.55rem)] font-normal leading-snug tracking-[-0.01em]">
                {row.text}
              </dd>
            </Reveal>
          ))}
        </dl>

        <Reveal className="mt-8">
          <a
            href={`${REPO}/blob/main/docs/PRIVACY_MODEL.md`}
            target="_blank"
            rel="noreferrer"
            className="inline-flex items-center gap-2 text-[0.95rem] font-medium text-on-band underline decoration-[var(--band-rule)] underline-offset-[0.3em] transition-[text-decoration-color] duration-300 hover:decoration-current"
          >
            Read the privacy model
            <span aria-hidden="true">→</span>
          </a>
        </Reveal>
      </div>
    </section>
  );
}
