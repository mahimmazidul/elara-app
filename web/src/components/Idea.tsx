import { Reveal } from "./ui";

export function Idea() {
  return (
    <section aria-labelledby="idea" className="py-24 sm:py-32">
      <div className="wrap">
        <h2 id="idea" className="sr-only">
          The idea
        </h2>
        <div className="grid gap-10 lg:grid-cols-[0.28fr_1fr] lg:gap-16">
          <Reveal>
            <p className="eyebrow lg:pt-3">The idea</p>
          </Reveal>
          <div>
            <Reveal>
              <p className="display text-[clamp(1.9rem,4.4vw,3.4rem)] leading-[1.12]">
                A calendar can tell you roughly where a cycle is. It cannot tell you how someone
                feels, or whether she would rather have company or <em>quiet</em> tonight.
              </p>
            </Reveal>
            <Reveal delay={120} className="mt-10 grid gap-6 md:grid-cols-2 md:gap-12">
              <p className="prose-quiet">
                Elara states what it actually knows — the dates it was given — shows how sure it is
                with a window instead of a confident single day, and turns the rest into something a
                partner can do.
              </p>
              <p className="prose-quiet">
                The most useful line on the home screen is not the countdown. It is the one under a
                suggestion that says{" "}
                <em className="font-display text-[1.12em] italic text-ink">“she said this”</em>,
                because that is the difference between care and guessing.
              </p>
            </Reveal>
          </div>
        </div>
      </div>
    </section>
  );
}
