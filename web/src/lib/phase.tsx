import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from "react";
import { phaseForDate, type PhaseKey } from "../data/content";

type Ctx = { phase: PhaseKey; setPhase: (p: PhaseKey) => void; picked: boolean };

const PhaseContext = createContext<Ctx | null>(null);

/**
 * The page is dressed in one of the app's four palettes. The date picks the
 * starting one; the visitor can change it. It is a visual sample, nothing more.
 */
export function PhaseProvider({ children }: { children: ReactNode }) {
  const [phase, setPhaseState] = useState<PhaseKey>(() => phaseForDate());
  const [picked, setPicked] = useState(false);

  useEffect(() => {
    document.documentElement.dataset.phase = phase;
  }, [phase]);

  const value = useMemo<Ctx>(
    () => ({
      phase,
      picked,
      setPhase: (p) => {
        setPicked(true);
        setPhaseState(p);
      },
    }),
    [phase, picked],
  );

  return <PhaseContext.Provider value={value}>{children}</PhaseContext.Provider>;
}

export function usePhase() {
  const ctx = useContext(PhaseContext);
  if (!ctx) throw new Error("usePhase must be used inside <PhaseProvider>");
  return ctx;
}
