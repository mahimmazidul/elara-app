import { LOCAL } from "../data/content";
import { Reveal } from "./ui";

export function Local() {
  return (
    <section aria-labelledby="local-title" className="border-t border-rule py-24 sm:py-32">
      <div className="wrap">
        <Reveal className="max-w-[44rem]">
          <p className="eyebrow">Local by default</p>
          <h2 id="local-title" className="display mt-4 text-[clamp(2.1rem,4.4vw,3.4rem)]">
            Written for a phone in <em>Bangladesh.</em>
          </h2>
          <p className="prose-quiet mt-5 max-w-[36rem]">
            Bangla is a first language for most of the people this is for, and the weather is not
            an afterthought. The prediction is the same either way; the rest of the app is not.
          </p>
        </Reveal>

        <dl className="mt-14 grid border-t border-rule sm:grid-cols-2 lg:grid-cols-3">
          {LOCAL.map((item, i) => (
            <Reveal
              key={item.term}
              delay={(i % 3) * 70}
              className="border-b border-rule py-7 sm:pr-8 lg:[&:nth-child(3n+2)]:px-8 lg:[&:nth-child(3n)]:pl-8 lg:[&:nth-child(3n)]:pr-0"
            >
              <dt className="display text-[1.55rem] leading-tight">{item.term}</dt>
              <dd className="mt-2 text-[0.98rem] text-muted">{item.line}</dd>
            </Reveal>
          ))}
        </dl>
      </div>
    </section>
  );
}
