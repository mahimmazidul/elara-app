import { createContext, useContext, useEffect, useState } from "react";

/** The phone-sized element that sheets and pages portal into. */
export const FrameCtx = createContext<HTMLElement | null>(null);
export const useFrame = () => useContext(FrameCtx);

/** Live width of the frame, for gestures. */
export function useFrameWidth(frame: HTMLElement | null) {
  const [w, setW] = useState(430);
  useEffect(() => {
    if (!frame) return;
    const ro = new ResizeObserver(() => setW(frame.clientWidth || 430));
    ro.observe(frame);
    setW(frame.clientWidth || 430);
    return () => ro.disconnect();
  }, [frame]);
  return w;
}
