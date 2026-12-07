import { useEffect, useRef, useState } from "react";
import { screens, type ScreenDef } from "../assets";
import { FEATURES } from "../data/content";
import { Phone } from "./Phone";
import { Reveal } from "./ui";

const featureScreens: ScreenDef[] = FEATURES.map((f) => screens[f.screen]);

/**
 * On wide screens the phone stays put while the text scrolls past it, and the
 * screen on the phone follows whichever point is at the middle of the window.
 * On a phone-sized viewport each point carries its own screen instead.
 */
export function Features() {
  const [active, setActive] = useState(0);
  const items = useRef<(HTMLLIElement | null)[]>([]);

  useEffect(() => {
    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (e.isIntersecting) setActive(Number(e.target.getAttribute("data-i")));
        }
      },
      { rootMargin: "-46% 0px -46% 0px", threshold: 0 },
    );
    items.current.forEach((el) => el && io.observe(el));
    return () => io.disconnect();
  }, []);

  return (
    <section id="what" aria-labelledby="what-title" className="border-t border-rule py-24 sm:py-32">
      <div className="wrap">
        <Reveal className="max-w-[44rem]">
          <p className="eyebrow">What it does</p>
          <h2 id="what-title" className="display mt-4 text-[clamp(2.1rem,4.6vw,3.6rem)]">
            Say what it knows. Say how sure it is. Then <em>be useful.</em>
          </h2>
        </Reveal>

        <div className="mt-16 grid gap-x-16 lg:mt-8 lg:grid-cols-[1fr_0.82fr]">
          <ol className="m-0 list-none p-0">
            {FEATURES.map((f, i) => (
              <li
                key={f.kicker}
                data-i={i}
                data-active={active === i}
                ref={(el) => {
                  items.current[i] = el;
                }}
                className="border-t border-rule py-12 transition-opacity duration-700 ease-out-soft first:border-t-0 lg:flex lg:min-h-[74vh] lg:flex-col lg:justify-center lg:border-t-0 lg:py-0 lg:data-[active=false]:opacity-35"
              >
                <Reveal>
                  <p className="eyebrow">{f.kicker}</p>
                  <h3 className="display mt-3 text-[clamp(1.7rem,3vw,2.5rem)]">{f.title}</h3>
                  <div className="prose-quiet mt-5 max-w-[32rem] space-y-4">
                    {f.body.map((p) => (
                      <p key={p}>{p}</p>
                    ))}
                  </div>
                </Reveal>

                <div className="mt-10 flex justify-center lg:hidden">
                  <Phone screens={[screens[f.screen]]} className="phone-inline" />
                </div>
              </li>
            ))}
          </ol>

          <div className="hidden lg:block">
            <div className="sticky top-0 flex h-svh items-center justify-center pt-8">
              <div className="relative">
                <Phone screens={featureScreens} index={active} className="phone-sticky" />
                <ul
                  aria-hidden="true"
                  className="absolute -left-8 top-1/2 m-0 flex -translate-y-1/2 list-none flex-col gap-2.5 p-0"
                >
                  {FEATURES.map((f, i) => (
                    <li
                      key={f.kicker}
                      className="h-1.5 w-1.5 rounded-full bg-ink transition-[opacity,transform] duration-500 ease-out-soft"
                      style={{
                        opacity: active === i ? 1 : 0.2,
                        transform: active === i ? "scale(1.5)" : "scale(1)",
                      }}
                    />
                  ))}
                </ul>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
