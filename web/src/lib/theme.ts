import { useSyncExternalStore } from "react";

export type Theme = "light" | "dark";

const KEY = "elara-theme";
const listeners = new Set<() => void>();

const read = (): Theme =>
  document.documentElement.classList.contains("dark") ? "dark" : "light";

function paint(theme: Theme) {
  const root = document.documentElement;
  root.classList.toggle("dark", theme === "dark");
  document
    .querySelector('meta[name="theme-color"]')
    ?.setAttribute("content", theme === "dark" ? "#0E0D0F" : "#F5F2EC");
  listeners.forEach((l) => l());
}

const reducedMotion = () =>
  window.matchMedia("(prefers-reduced-motion: reduce)").matches;

/** Switch theme. Cross-fades the whole page when the browser can, eases colours otherwise. */
export function setTheme(next: Theme) {
  try {
    localStorage.setItem(KEY, next);
  } catch {
    /* private mode: the choice just will not persist */
  }
  const doc = document as Document & {
    startViewTransition?: (cb: () => void) => unknown;
  };
  if (doc.startViewTransition && !reducedMotion()) {
    doc.startViewTransition(() => paint(next));
    return;
  }
  const root = document.documentElement;
  if (!reducedMotion()) {
    root.classList.add("theme-fade");
    window.setTimeout(() => root.classList.remove("theme-fade"), 450);
  }
  paint(next);
}

/** Follow the system while the visitor has not chosen. Call once at startup. */
export function followSystemTheme() {
  const mq = window.matchMedia("(prefers-color-scheme: dark)");
  mq.addEventListener("change", (e) => {
    let saved: string | null = null;
    try {
      saved = localStorage.getItem(KEY);
    } catch {
      /* ignore */
    }
    if (!saved) paint(e.matches ? "dark" : "light");
  });
}

const subscribe = (cb: () => void) => {
  listeners.add(cb);
  return () => listeners.delete(cb);
};

export function useTheme() {
  const theme = useSyncExternalStore(subscribe, read, () => "light" as Theme);
  return { theme, setTheme, toggle: () => setTheme(theme === "dark" ? "light" : "dark") };
}
