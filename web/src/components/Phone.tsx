import { Fragment } from "react";
import type { ScreenDef } from "../assets";

type Props = {
  screens: ScreenDef[];
  /** Which of the screens is showing. The rest are stacked underneath and cross-fade. */
  index?: number;
  /** 'auto' follows the page theme; 'light' / 'dark' pin it. */
  mode?: "auto" | "light" | "dark";
  eager?: boolean;
  className?: string;
};

/**
 * A plain device frame around the real renders. No notch, no fake status bar:
 * the screenshots are the app's own, and are shown as they were rendered.
 */
export function Phone({ screens, index = 0, mode = "auto", eager = false, className = "" }: Props) {
  const loading = eager ? "eager" : "lazy";

  return (
    <div className={`phone ${className}`}>
      <div className="phone-screen">
        {screens.map((s, i) => {
          const active = i === index;
          const pinned = mode !== "auto";

          if (pinned) {
            // A pinned phone is a deliberate light/dark comparison, not an
            // auto-theme phone. Keep the selected variant on the element so
            // the root theme cannot hide it or accidentally reveal its pair.
            const variant = mode === "dark" && s.dark ? "dark" : "light";
            const src = variant === "dark" ? s.dark! : s.light;
            return (
              <img
                key={i}
                className="shot"
                data-active={active}
                data-mode={mode}
                data-variant={variant}
                data-has-dark={Boolean(s.dark)}
                data-pinned="true"
                src={src}
                alt={active ? s.alt : ""}
                aria-hidden={!active}
                loading={loading}
                decoding="async"
                draggable={false}
              />
            );
          }

          return (
            <Fragment key={i}>
              <img
                className="shot"
                data-active={active}
                data-mode="auto"
                data-variant="light"
                data-has-dark={Boolean(s.dark)}
                data-dim={!s.dark ? "true" : undefined}
                src={s.light}
                alt={active ? s.alt : ""}
                aria-hidden={!active}
                loading={loading}
                decoding="async"
                draggable={false}
              />
              {s.dark && (
                <img
                  className="shot"
                  data-active={active}
                  data-mode="auto"
                  data-variant="dark"
                  src={s.dark}
                  alt=""
                  aria-hidden="true"
                  loading={loading}
                  decoding="async"
                  draggable={false}
                />
              )}
            </Fragment>
          );
        })}
      </div>
    </div>
  );
}
