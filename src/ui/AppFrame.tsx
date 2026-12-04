// The phone-sized frame. Full-bleed on a phone; a centred device-sized column
// on a desktop. Sheets and pages portal into it, so nothing escapes the "screen".

import { useState, type ReactNode } from "react";
import { cn } from "@/utils/cn";
import { usePhase } from "@/store/hooks";
import { FrameCtx } from "./frame";

export function AppFrame({ children }: { children: ReactNode }) {
  const [frame, setFrame] = useState<HTMLDivElement | null>(null);
  const phase = usePhase();
  return (
    <FrameCtx.Provider value={frame}>
      <div className="grid min-h-dvh place-items-center sm:p-6">
        <div
          ref={setFrame}
          className={cn(
            `phase-${phase}`,
            "relative isolate h-dvh w-full overflow-hidden bg-paper text-ink transition-colors duration-700",
            "sm:h-[min(920px,calc(100dvh-48px))] sm:max-w-[430px] sm:rounded-[48px]",
            "sm:shadow-[0_0_0_1px_rgb(0_0_0/0.1),0_0_0_9px_rgb(255_255_255/0.5),0_50px_110px_-30px_rgb(0_0_0/0.55)]",
          )}
        >
          {children}
        </div>
      </div>
    </FrameCtx.Provider>
  );
}
