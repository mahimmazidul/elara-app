// The navigator. Four tabs live in a root layer; pushed pages slide over it.
// Each layer follows the page directly above it (parallax + dim), frame by
// frame, which is what makes the edge-swipe back gesture feel physical.

import { animate, motion, useMotionValue, type MotionValue } from "motion/react";
import { useEffect, useLayoutEffect, useRef, type ReactNode } from "react";
import Calendar from "@/screens/calendar/Calendar";
import Insights from "@/screens/insights/Insights";
import { LogSheet } from "@/screens/log/LogSheet";
import AboutPage from "@/screens/settings/AboutPage";
import { AppearancePage, LocationPage, NotificationsPage } from "@/screens/settings/AppPages";
import CycleModePage from "@/screens/settings/CycleModePage";
import { HealthPage, TopicPage } from "@/screens/settings/HealthPages";
import { RemindersPage, SymptomsPage } from "@/screens/settings/ListPages";
import PreferencesPage from "@/screens/settings/PreferencesPage";
import PrivacyPage from "@/screens/settings/PrivacyPage";
import Settings from "@/screens/settings/Settings";
import MoonPage from "@/screens/today/MoonPage";
import NotesPage from "@/screens/today/NotesPage";
import PhasePage from "@/screens/today/PhasePage";
import Today from "@/screens/today/Today";
import WeatherPage from "@/screens/today/WeatherPage";
import { TABS, useNav, type PageEntry, type Route, type Tab } from "@/store/nav";
import { cn } from "@/utils/cn";
import { useFrame, useFrameWidth } from "./frame";
import { EASE } from "./motion";
import { TabBar } from "./TabBar";
import { Toaster } from "./Toaster";

const SCREENS: Record<Tab, ReactNode> = {
  today: <Today />,
  calendar: <Calendar />,
  insights: <Insights />,
  settings: <Settings />,
};

function renderRoute(r: Route): ReactNode {
  switch (r.name) {
    case "phase": return <PhasePage route={r} />;
    case "moon": return <MoonPage />;
    case "weather": return <WeatherPage />;
    case "notes": return <NotesPage />;
    case "cycleMode": return <CycleModePage />;
    case "preferences": return <PreferencesPage />;
    case "symptoms": return <SymptomsPage />;
    case "reminders": return <RemindersPage />;
    case "notifications": return <NotificationsPage />;
    case "location": return <LocationPage />;
    case "appearance": return <AppearancePage />;
    case "health": return <HealthPage />;
    case "topic": return <TopicPage route={r} />;
    case "privacy": return <PrivacyPage />;
    case "about": return <AboutPage />;
  }
}

/** x position of every page, so the layer beneath can follow the one above. */
const pageX = new Map<number, MotionValue<number>>();

function useUnder(aboveId: number | undefined, W: number) {
  const x = useMotionValue(0);
  const dim = useMotionValue(0);
  useEffect(() => {
    const src = aboveId == null ? undefined : pageX.get(aboveId);
    if (!src) { x.set(0); dim.set(0); return; }
    const update = () => {
      const p = 1 - Math.min(1, Math.max(0, src.get() / W));
      x.set(-p * W * 0.26);
      dim.set(p * 0.16);
    };
    update();
    return src.on("change", update);
  }, [aboveId, W, x, dim]);
  return { x, dim };
}

/** Swipe left or right anywhere on a tab (except carousels and the calendar grid) to change tab. */
function useTabSwipe(ref: React.RefObject<HTMLElement | null>) {
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    let sx = 0, sy = 0, st = 0, ok = false;
    const down = (e: TouchEvent) => {
      const t = e.target as HTMLElement;
      ok = e.touches.length === 1 && !t.closest("[data-noswipe], input, textarea, [role=dialog]");
      sx = e.touches[0].clientX; sy = e.touches[0].clientY; st = Date.now();
    };
    const up = (e: TouchEvent) => {
      if (!ok) return;
      const dx = e.changedTouches[0].clientX - sx;
      const dy = e.changedTouches[0].clientY - sy;
      if (Math.abs(dx) > 70 && Math.abs(dx) > Math.abs(dy) * 1.7 && Date.now() - st < 650) {
        const { tab, setTab } = useNav.getState();
        const next = TABS[TABS.indexOf(tab) + (dx < 0 ? 1 : -1)];
        if (next) setTab(next);
      }
    };
    el.addEventListener("touchstart", down, { passive: true });
    el.addEventListener("touchend", up, { passive: true });
    return () => { el.removeEventListener("touchstart", down); el.removeEventListener("touchend", up); };
  }, [ref]);
}

function Dim({ opacity }: { opacity: MotionValue<number> }) {
  return <motion.div style={{ opacity }} className="pointer-events-none absolute inset-0 z-[60] bg-black" />;
}

function RootLayer({ aboveId, W }: { aboveId?: number; W: number }) {
  const { x, dim } = useUnder(aboveId, W);
  const tab = useNav((s) => s.tab);
  const visited = useRef(new Set<Tab>());
  visited.current.add(tab);
  const ref = useRef<HTMLDivElement>(null);
  useTabSwipe(ref);

  return (
    <motion.div ref={ref} style={{ x, zIndex: 0 }} className="absolute inset-0 bg-paper" inert={aboveId != null}>
      {TABS.map(
        (t) =>
          visited.current.has(t) && (
            <div key={t} className={cn("absolute inset-0", t === tab ? "tab-in" : "hidden")} aria-hidden={t !== tab}>
              {SCREENS[t]}
            </div>
          ),
      )}
      <TabBar />
      <Dim opacity={dim} />
    </motion.div>
  );
}

function PageLayer({ entry, index, aboveId, W }: { entry: PageEntry; index: number; aboveId?: number; W: number }) {
  const remove = useNav((s) => s.remove);
  const pop = useNav((s) => s.pop);
  const x = useMotionValue(W);
  const under = useUnder(aboveId, W);
  const drag = useRef<{ x0: number; t0: number } | null>(null);

  useLayoutEffect(() => {
    pageX.set(entry.id, x);
    return () => { pageX.delete(entry.id); };
  }, [entry.id, x]);

  useEffect(() => {
    const c = animate(x, 0, { duration: 0.5, ease: EASE });
    return () => c.stop();
  }, [x]);

  useEffect(() => {
    if (!entry.leaving) return;
    const c = animate(x, W, { duration: 0.38, ease: EASE, onComplete: () => remove(entry.id) });
    return () => c.stop();
  }, [entry.leaving, entry.id, W, x, remove]);

  const covered = aboveId != null;
  return (
    <motion.div
      style={{ x, zIndex: index * 2 }}
      className="absolute inset-0"
      inert={covered || !!entry.leaving}
    >
      <motion.div style={{ x: under.x }} className="absolute inset-0 bg-paper shadow-[-18px_0_44px_-16px_rgb(0_0_0/0.3)]">
        {renderRoute(entry.route)}
        <Dim opacity={under.dim} />
      </motion.div>
      {/* the left edge is reserved for the back gesture */}
      {!covered && !entry.leaving && (
        <div
          className="absolute inset-y-0 left-0 z-50 w-5 touch-none"
          onPointerDown={(e) => {
            e.currentTarget.setPointerCapture(e.pointerId);
            drag.current = { x0: e.clientX, t0: performance.now() };
          }}
          onPointerMove={(e) => {
            if (drag.current) x.set(Math.max(0, e.clientX - drag.current.x0));
          }}
          onPointerUp={(e) => {
            const d = drag.current;
            drag.current = null;
            if (!d) return;
            const dx = e.clientX - d.x0;
            const v = dx / Math.max(1, performance.now() - d.t0);
            if (dx > W * 0.33 || (v > 0.55 && dx > 40)) pop();
            else animate(x, 0, { duration: 0.3, ease: EASE });
          }}
          onPointerCancel={() => { drag.current = null; animate(x, 0, { duration: 0.3, ease: EASE }); }}
        />
      )}
    </motion.div>
  );
}

export function Shell() {
  const frame = useFrame();
  const W = useFrameWidth(frame);
  const stack = useNav((s) => s.stack);

  return (
    <>
      <RootLayer aboveId={stack[0]?.id} W={W} />
      {stack.map((p, i) => (
        <PageLayer key={p.id} entry={p} index={i + 1} aboveId={stack[i + 1]?.id} W={W} />
      ))}
      <LogSheet />
      <Toaster />
    </>
  );
}
