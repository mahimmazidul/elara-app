// Notifications, location and appearance.

import { useMemo, useState } from "react";
import districtData from "@/content/districts.json";
import { useToast } from "@/store/nav";
import { useStore } from "@/store/useStore";
import type { ThemeMode } from "@/domain/types";
import { Icon } from "@/ui/Icon";
import { Button, Chip, Disclosure, Field, Group, Overline, Row, TextInput, Toggle } from "@/ui/primitives";
import { HERO_BG, PV } from "@/ui/phase";
import { PHASES, PHASE_LABEL } from "@/domain/types";
import { Screen } from "@/ui/Screen";
import { cn } from "@/utils/cn";
import { motion } from "motion/react";
import { SPRING } from "@/ui/motion";

// ---------------------------------------------------------------- notifications
export function NotificationsPage() {
  const n = useStore((s) => s.settings.notifications);
  const set = useStore((s) => s.setNotifications);
  const sub = cn("transition-opacity duration-300", !n.enabled && "pointer-events-none opacity-45");
  const tog = (key: "window" | "supplies" | "care" | "climate", title: string, subtitle: string) => (
    <Row key={key} title={title} subtitle={subtitle} trailing={<Toggle checked={n[key]} onChange={(v) => set({ [key]: v })} label={title} />} />
  );
  return (
    <Screen back title="Notifications" subtitle="Reminders are scheduled on this device. Nothing is sent to a server.">
      <div className="space-y-8">
        <Group>
          <Row
            icon="bell"
            title="Enable notifications"
            subtitle="Master switch for all reminders."
            trailing={<Toggle checked={n.enabled} onChange={(v) => set({ enabled: v })} label="Enable notifications" />}
          />
        </Group>
        <div className={sub}>
          <Group label="Remind me about">
            {tog("window", "Period window approaching", "A quiet note a few days before the estimated window opens.")}
            {tog("supplies", "Supplies", "A nudge to restock before bleeding is expected.")}
            {tog("care", "Plans I set", "The care reminders you add yourself.")}
            {tog("climate", "Climate spike", "When heat index or PM2.5 rises sharply.")}
          </Group>
        </div>
        <div className={sub}>
          <Group
            label="On the lock screen"
            footer="Off by default. Android is also told to treat every reminder as private, so the text stays off the lock screen either way."
          >
            <Row
              title="Show cycle details in reminders"
              subtitle="Otherwise reminders say only that there is a note waiting."
              trailing={<Toggle checked={n.showDetails} onChange={(v) => set({ showDetails: v })} label="Show cycle details" />}
            />
          </Group>
        </div>
        <p className="px-2 text-[13px] leading-snug text-ink-3">Web prototype: these switches are saved, but a browser cannot schedule background reminders. The native app does.</p>
      </div>
    </Screen>
  );
}

// ------------------------------------------------------------------- location
const { divisions, districts } = districtData as {
  divisions: string[];
  districts: { division: string; name: string; lat: number; lon: number }[];
};

export function LocationPage() {
  const loc = useStore((s) => s.settings.location);
  const setSettings = useStore((s) => s.setSettings);
  const show = useToast((s) => s.show);
  const [division, setDivision] = useState(() => districts.find((d) => loc.label.startsWith(d.name + ","))?.division ?? "Dhaka");
  const [q, setQ] = useState("");
  const [lat, setLat] = useState(String(loc.lat));
  const [lon, setLon] = useState(String(loc.lon));

  const list = useMemo(() => {
    const t = q.trim().toLowerCase();
    return t ? districts.filter((d) => d.name.toLowerCase().includes(t)) : districts.filter((d) => d.division === division);
  }, [q, division]);

  const pick = (d: (typeof districts)[number]) => {
    setSettings({ location: { label: `${d.name}, ${d.division}`, lat: d.lat, lon: d.lon, custom: false } });
    setLat(String(d.lat));
    setLon(String(d.lon));
    show(`Location set to ${d.name}`);
  };
  const validCustom = Number.isFinite(+lat) && Number.isFinite(+lon) && Math.abs(+lat) <= 90 && Math.abs(+lon) <= 180 && lat !== "" && lon !== "";

  return (
    <Screen back title="Location" subtitle="Used for heat index and air quality. Picked from a list, stored here, never looked up from your address.">
      <div className="space-y-7">
        <div className="flex items-center gap-4 rounded-[28px] bg-card p-5 shadow-card">
          <div className="grid size-12 place-items-center rounded-full bg-phase/20 text-phase-ink"><Icon name="pin" size={22} /></div>
          <div>
            <div className="display text-[22px] font-medium leading-tight">{loc.label}</div>
            <div className="tnum text-[13.5px] text-ink-2">{loc.lat.toFixed(2)}, {loc.lon.toFixed(2)}{loc.custom ? " · typed by hand" : ""}</div>
          </div>
        </div>

        <TextInput value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search all 64 districts" aria-label="Search districts" />

        {!q && (
          <div data-noswipe className="no-scrollbar -mx-6 flex gap-2 overflow-x-auto px-6">
            {divisions.map((d) => (
              <Chip key={d} selected={d === division} onClick={() => setDivision(d)}>{d}</Chip>
            ))}
          </div>
        )}

        <Group>
          {list.length ? (
            list.map((d) => {
              const on = loc.label === `${d.name}, ${d.division}`;
              return (
                <Row
                  key={d.name}
                  title={d.name}
                  subtitle={q ? d.division : undefined}
                  chevron={false}
                  trailing={<span className="grid size-6 place-items-center">{on && <Icon name="check" size={20} className="text-phase-ink" stroke={2.6} />}</span>}
                  onClick={() => pick(d)}
                />
              );
            })
          ) : (
            <Row title="No district matches" subtitle="Try a shorter name, or type coordinates below." />
          )}
        </Group>

        <section className="rounded-[28px] border border-dashed border-line-strong p-6">
          <Disclosure title="Somewhere outside Bangladesh">
            <div className="space-y-4 pt-2">
              <div className="grid grid-cols-2 gap-3">
                <Field label="Latitude"><TextInput inputMode="decimal" value={lat} onChange={(e) => setLat(e.target.value)} /></Field>
                <Field label="Longitude"><TextInput inputMode="decimal" value={lon} onChange={(e) => setLon(e.target.value)} /></Field>
              </div>
              <Button
                full
                variant="secondary"
                disabled={!validCustom}
                onClick={() => {
                  setSettings({ location: { label: `${(+lat).toFixed(2)}, ${(+lon).toFixed(2)}`, lat: +lat, lon: +lon, custom: true } });
                  show("Location saved");
                }}
              >
                Save coordinates
              </Button>
            </div>
          </Disclosure>
        </section>
      </div>
    </Screen>
  );
}

// ----------------------------------------------------------------- appearance
function Preview({ mode }: { mode: "light" | "dark" | "split" }) {
  const body = (m: "light" | "dark") => (
    <div data-theme={m} className="phase-ovulatory absolute inset-0 space-y-2 bg-paper p-3">
      <div className="h-1.5 w-8 rounded-full bg-ink" />
      <div className="h-[46px] rounded-xl bg-phase-hero" />
      <div className="h-5 rounded-lg bg-card shadow-card" />
      <div className="h-5 w-3/4 rounded-lg bg-card shadow-card" />
    </div>
  );
  return (
    <div className="relative h-[132px] w-full overflow-hidden rounded-[20px] ring-1 ring-line-strong">
      {mode === "split" ? (
        <>
          {body("light")}
          <div className="absolute inset-0" style={{ clipPath: "polygon(100% 0, 100% 100%, 0 100%)" }}>{body("dark")}</div>
        </>
      ) : (
        body(mode)
      )}
    </div>
  );
}

export function AppearancePage() {
  const theme = useStore((s) => s.settings.theme);
  const setSettings = useStore((s) => s.setSettings);
  const opts: { v: ThemeMode; label: string; p: "light" | "dark" | "split" }[] = [
    { v: "system", label: "System", p: "split" },
    { v: "light", label: "Light", p: "light" },
    { v: "dark", label: "Dark", p: "dark" },
  ];
  return (
    <Screen back title="Appearance" subtitle="The same screens in either light. The phase colour carries over; nothing else changes.">
      <div className="grid grid-cols-3 gap-3">
        {opts.map((o) => {
          const on = theme === o.v;
          return (
            <motion.button
              key={o.v}
              whileTap={{ scale: 0.95 }}
              transition={SPRING}
              onClick={() => setSettings({ theme: o.v })}
              role="radio"
              aria-checked={on}
              className="text-left"
            >
              <div className={cn("rounded-[24px] p-1.5 transition-shadow duration-300", on ? "ring-2 ring-phase-hero" : "ring-1 ring-transparent")}>
                <Preview mode={o.p} />
              </div>
              <div className={cn("mt-2.5 flex items-center justify-center gap-1.5 text-[15px] font-semibold", on ? "text-ink" : "text-ink-2")}>
                {on && <Icon name="check" size={15} stroke={3} className="text-phase-ink" />}
                {o.label}
              </div>
            </motion.button>
          );
        })}
      </div>
      <section className="mt-11">
        <Overline className="mb-3 px-1">The four phases</Overline>
        <div className="grid grid-cols-4 gap-2.5">
          {PHASES.map((k) => (
            <div key={k}>
              <div className="grain relative isolate h-[84px] overflow-hidden rounded-[22px] shadow-card" style={{ ["--phase-hero" as string]: PV[k].hero, background: HERO_BG }} />
              <div className="mt-2 text-center text-[12.5px] font-medium text-ink-2">{PHASE_LABEL[k]}</div>
            </div>
          ))}
        </div>
        <p className="mt-5 px-1 text-[14px] leading-snug text-ink-2">
          One colour per phase, used big in exactly one place per screen and quietly everywhere else. The app takes on today’s phase.
        </p>
      </section>
      <p className="mt-8 px-1 text-[14px] leading-snug text-ink-2">
        Animations follow the system’s “reduce motion” setting. With it on, screens simply appear.
      </p>
    </Screen>
  );
}
