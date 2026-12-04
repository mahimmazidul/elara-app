// Navigation + transient UI state. A stack of pushed pages sits above four
// tabs, exactly like a native navigator. Popped pages stay in the stack,
// flagged `leaving`, until their exit animation ends, so the page underneath
// can follow the page above frame by frame. The browser's back button is wired
// to the stack so "back" always does the expected thing.

import { create } from "zustand";
import type { PhaseKey } from "@/domain/types";

export type Tab = "today" | "calendar" | "insights" | "settings";
export const TABS: Tab[] = ["today", "calendar", "insights", "settings"];

export type Route =
  | { name: "phase"; phase?: PhaseKey }
  | { name: "moon" }
  | { name: "weather" }
  | { name: "notes" }
  | { name: "cycleMode" }
  | { name: "preferences" }
  | { name: "symptoms" }
  | { name: "reminders" }
  | { name: "notifications" }
  | { name: "location" }
  | { name: "appearance" }
  | { name: "health" }
  | { name: "topic"; id: string }
  | { name: "privacy" }
  | { name: "about" };

export type LogStep = "menu" | "period" | "symptom" | "plan";

export interface PageEntry { id: number; route: Route; leaving?: boolean }

interface Nav {
  tab: Tab;
  dir: 1 | -1;
  stack: PageEntry[];
  log: { step: LogStep; date?: string } | null;
  setTab: (t: Tab) => void;
  push: (r: Route) => void;
  pop: () => void;
  remove: (id: number) => void;
  openLog: (step?: LogStep, date?: string) => void;
  closeLog: () => void;
}

let seq = 0;
const live = (s: PageEntry[]) => s.filter((p) => !p.leaving);

export const useNav = create<Nav>((set, get) => ({
  tab: "today",
  dir: 1,
  stack: [],
  log: null,
  setTab: (t) => {
    const cur = get().tab;
    if (t === cur) return;
    set({ tab: t, dir: TABS.indexOf(t) > TABS.indexOf(cur) ? 1 : -1 });
  },
  push: (route) => {
    const stack = [...get().stack, { id: ++seq, route }];
    history.pushState({ depth: live(stack).length }, "");
    set({ stack });
  },
  pop: () => {
    const l = live(get().stack);
    if (!l.length) return;
    if ((history.state?.depth ?? 0) > 0) history.back();
    else set({ stack: get().stack.map((p) => (p.id === l[l.length - 1].id ? { ...p, leaving: true } : p)) });
  },
  remove: (id) => set((s) => ({ stack: s.stack.filter((p) => p.id !== id) })),
  openLog: (step = "menu", date) => set({ log: { step, date } }),
  closeLog: () => set({ log: null }),
}));

if (typeof window !== "undefined") {
  history.replaceState({ depth: 0 }, "");
  window.addEventListener("popstate", (e) => {
    const depth = (e.state?.depth as number | undefined) ?? 0;
    useNav.setState((s) => {
      let n = 0;
      return {
        stack: s.stack.map((p) => {
          if (p.leaving) return p;
          n += 1;
          return n > depth ? { ...p, leaving: true } : p;
        }),
      };
    });
  });
}

// ---- toasts: a short message, optionally with one action (usually Undo)
export interface Toast { id: number; message: string; action?: { label: string; run: () => void } }
interface ToastState {
  toast: Toast | null;
  show: (message: string, action?: Toast["action"]) => void;
  dismiss: () => void;
}
let tseq = 0;
let timer: ReturnType<typeof setTimeout> | undefined;
export const useToast = create<ToastState>((set) => ({
  toast: null,
  show: (message, action) => {
    clearTimeout(timer);
    const id = ++tseq;
    set({ toast: { id, message, action } });
    timer = setTimeout(() => set((s) => (s.toast?.id === id ? { toast: null } : s)), action ? 5200 : 2800);
  },
  dismiss: () => set({ toast: null }),
}));
