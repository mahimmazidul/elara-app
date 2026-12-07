import { icon } from "../assets";
import { AUTHOR, REPO } from "../data/content";
import { Reveal } from "./ui";

const LINKS = [
  { label: "Source code", href: REPO },
  { label: "Releases", href: `${REPO}/releases` },
  { label: "Privacy model", href: `${REPO}/blob/main/docs/PRIVACY_MODEL.md` },
  { label: "How the estimate works", href: `${REPO}/blob/main/docs/PREDICTION.md` },
  { label: "Licence · AGPL-3.0", href: `${REPO}/blob/main/LICENSE` },
];

export function Footer() {
  return (
    <footer className="border-t border-rule pb-12 pt-20">
      <div className="wrap">
        <div className="grid gap-12 lg:grid-cols-[0.8fr_1.2fr] lg:gap-20">
          <Reveal>
            <p className="eyebrow">The name</p>
          </Reveal>
          <Reveal delay={80}>
            <p className="display max-w-[40rem] text-[clamp(1.3rem,2.2vw,1.7rem)] font-normal leading-[1.4] tracking-[-0.01em]">
              Elara is a mortal woman in Greek myth — daughter of Orchomenus, mother of the giant
              Tityos by Zeus — who carried her child hidden beneath the earth.
            </p>
            <p className="prose-quiet mt-5 max-w-[38rem] text-[0.97rem]">
              The myth says nothing about the moon, fertility or the body, and she is not a lunar
              goddess in any ancient source; a moon of Jupiter carries her name. The name here is a
              modern, open reading of one thing the two share: something carried quietly, for a long
              time, by someone else. The moon in the interface is a motif for that rhythm, not a
              claim about the myth.
            </p>
          </Reveal>
        </div>

        <Reveal className="mt-20 grid gap-12 border-t border-rule pt-12 md:grid-cols-[1.2fr_1fr] md:gap-16">
          <div>
            <div className="flex items-center gap-3">
              <img src={icon} alt="" width="40" height="40" className="size-10 rounded-[11px]" />
              <span className="display text-[1.8rem] leading-none">Elara</span>
            </div>
            <p className="mt-5 max-w-[34rem] text-[0.95rem] text-muted">
              The algorithm was not tested with a partner. I don't have one right now, so the
              suggestions are written from reading, not from shared nights. If you use it with
              someone, tell me what the screen got right and what it missed.
            </p>
            <p className="mt-4 max-w-[34rem] text-[0.95rem] text-muted">
              Built by{" "}
              <a className="link" href={AUTHOR} target="_blank" rel="noreferrer">
                Md. Mazidul Islam Mahim
              </a>
              . Typeface: Hind Siliguri (SIL OFL), with Newsreader for headings on this page. Ideas
              and prior art: OpenCiclo (Apache-2.0), Flowlytics (AGPL-3.0), DRIP. The prediction
              engine is <code className="font-sans text-[0.92em] text-ink-2">elara-core</code>, Elara's
              own ensemble.
            </p>
          </div>

          <ul className="m-0 list-none p-0">
            {LINKS.map((l) => (
              <li key={l.href}>
                <a
                  href={l.href}
                  target="_blank"
                  rel="noreferrer"
                  className="group flex items-center justify-between gap-4 border-b border-rule py-3.5 text-[0.97rem] text-ink-2 transition-colors duration-300 hover:text-ink first:border-t"
                >
                  {l.label}
                  <span
                    aria-hidden="true"
                    className="translate-x-0 text-muted transition-transform duration-300 ease-out-soft group-hover:translate-x-1 group-hover:text-ink"
                  >
                    →
                  </span>
                </a>
              </li>
            ))}
          </ul>
        </Reveal>

        <p className="mt-14 text-[0.82rem] text-muted">
          Elara is a record and an estimate built from it. Where contraception or a diagnosis is the
          question it points you to a clinician: a fertile window guessed from a calendar makes no
          day safe.
        </p>
      </div>
    </footer>
  );
}
