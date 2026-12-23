import { downloadUrl, PRIMARY_BUILD, RELEASE, REPO } from "../data/content";
import { IconDownload, Reveal } from "./ui";

const STEPS = [
  {
    title: "Download the APK",
    text: "The 64-bit build is the small one, and it covers almost every phone made since 2015.",
  },
  {
    title: "Open it",
    text: "Android will ask you to confirm the install, and Play Protect may ask once about installing from outside the store. Elara is not on the Play Store.",
  },
  {
    title: "Tell it once",
    text: "Pick a mode, add a period start or two, and the first estimate arrives with its window.",
  },
];

export function Install() {
  const others = RELEASE.builds.slice(1);

  return (
    <section id="install" aria-labelledby="install-title" className="border-t border-rule py-24 sm:py-32">
      <div className="wrap grid grid-cols-[minmax(0,1fr)] gap-14 lg:grid-cols-[1fr_1fr] lg:gap-20">
        <div className="min-w-0">
          <Reveal>
            <p className="eyebrow">Install</p>
            <h2 id="install-title" className="display mt-4 text-[clamp(2.1rem,4.4vw,3.4rem)]">
              One file, <em>straight from GitHub.</em>
            </h2>
          </Reveal>

          <ol className="m-0 mt-10 list-none p-0">
            {STEPS.map((s, i) => (
              <Reveal as="li" key={s.title} delay={i * 70} className="flex gap-5 border-t border-rule py-5 last:border-b">
                <span
                  aria-hidden="true"
                  className="display w-6 shrink-0 text-[1.5rem] italic leading-none text-accent-ink"
                >
                  {i + 1}
                </span>
                <div>
                  <h3 className="m-0 text-[1.02rem] font-semibold">{s.title}</h3>
                  <p className="mt-1 text-[0.97rem] text-muted">{s.text}</p>
                </div>
              </Reveal>
            ))}
          </ol>
        </div>

        <Reveal delay={100} className="min-w-0">
          <div className="rounded-[1.5rem] border border-rule bg-card p-5 sm:p-9">
            <div className="flex flex-col items-start gap-2 sm:flex-row sm:items-baseline sm:justify-between sm:gap-4">
              <p className="display text-[1.9rem] leading-none">Elara {RELEASE.version}</p>
              <p className="text-[0.85rem] tabular-nums text-muted">Android {RELEASE.minAndroid}+</p>
            </div>

            <a
              href={downloadUrl(PRIMARY_BUILD.file)}
              className="btn btn-primary mt-7 w-full whitespace-normal px-4 py-4 text-center text-[0.98rem] leading-tight sm:px-[1.4rem] sm:text-[1.02rem]"
            >
              <IconDownload className="shrink-0" />
              <span>Download for Android</span>
            </a>
            <p className="mt-3 text-center text-[0.84rem] text-muted">
              {PRIMARY_BUILD.label} · {PRIMARY_BUILD.size} — {PRIMARY_BUILD.note.toLowerCase()}
            </p>

            <div className="mt-8 border-t border-rule pt-5">
              <p className="text-[0.78rem] font-semibold uppercase tracking-[0.12em] text-muted">
                Other builds
              </p>
              <ul className="m-0 mt-2 list-none p-0">
                {others.map((b) => (
                  <li key={b.id}>
                    <a
                      href={downloadUrl(b.file)}
                      className="group flex items-baseline justify-between gap-4 border-b border-rule py-3 last:border-b-0"
                    >
                      <span className="min-w-0">
                        <span className="font-medium transition-colors duration-300 group-hover:text-accent-ink">
                          {b.label}
                        </span>
                        <span className="ml-2 text-[0.88rem] text-muted">{b.note}</span>
                      </span>
                      <span className="shrink-0 text-[0.88rem] tabular-nums text-muted">{b.size}</span>
                    </a>
                  </li>
                ))}
              </ul>
            </div>
          </div>

          <p className="mt-6 text-[0.92rem] text-muted">
            <strong className="font-semibold text-ink-2">Why not the Play Store?</strong> A listing
            means a $25 developer account, a review queue and a data-safety form, to say what this
            page says: nothing is collected. The APK is built from source you can{" "}
            <a className="link" href={REPO} target="_blank" rel="noreferrer">
              read
            </a>
            , signed, and published on the{" "}
            <a className="link" href={`${REPO}/releases/latest`} target="_blank" rel="noreferrer">
              releases page
            </a>
            . Building it yourself gives the same file.
          </p>
        </Reveal>
      </div>
    </section>
  );
}
