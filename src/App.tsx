import { MotionConfig } from "motion/react";
import { useEffect } from "react";
import Onboarding from "@/screens/Onboarding";
import { useClimateLoader, useToday } from "@/store/hooks";
import { useStore } from "@/store/useStore";
import { AppFrame } from "@/ui/AppFrame";
import { Shell } from "@/ui/Shell";

/** Applies light/dark to the document, following the system when asked to. */
function useTheme() {
  const theme = useStore((s) => s.settings.theme);
  useEffect(() => {
    const mq = window.matchMedia("(prefers-color-scheme: dark)");
    const apply = () => {
      const dark = theme === "dark" || (theme === "system" && mq.matches);
      document.documentElement.dataset.theme = dark ? "dark" : "light";
      document.querySelector('meta[name="theme-color"]')?.setAttribute("content", dark ? "#0e0d0f" : "#f5f2ec");
    };
    apply();
    mq.addEventListener("change", apply);
    return () => mq.removeEventListener("change", apply);
  }, [theme]);
}

export default function App() {
  const consent = useStore((s) => s.consent);
  const hasCycles = useStore((s) => s.cycles.length > 0);
  const mode = useStore((s) => s.settings.mode);
  const anchor = useStore((s) => s.anchorSample);
  const today = useToday();

  useTheme();
  useClimateLoader();
  // The built-in sample household always opens mid-story, whenever it is opened.
  useEffect(() => anchor(today), [anchor, today]);

  const needsDate = !hasCycles && mode === "predicting";

  return (
    <MotionConfig reducedMotion="user">
      <AppFrame>{!consent || needsDate ? <Onboarding /> : <Shell />}</AppFrame>
    </MotionConfig>
  );
}
