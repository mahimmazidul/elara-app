import { useMemo } from "react";
import { dateKey, parseKey } from "@/domain/dates";
import { SEASON_LABEL, SEASON_NOTE, heatBand, pmBand } from "@/domain/climate";
import { dayInfo } from "@/domain/prediction";
import { useClimate, useForecast, useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { HeatChart } from "@/ui/charts";
import { Badge, Disclosure, Group, Overline, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

export default function WeatherPage() {
  const today = useToday();
  const fc = useForecast();
  const cycles = useStore((s) => s.cycles);
  const mode = useStore((s) => s.settings.mode);
  const loc = useStore((s) => s.settings.location);
  const push = useNav((s) => s.push);
  const climate = useClimate();
  const c = climate.today;

  const phaseAt = useMemo(
    () => (d: string) => (mode === "predicting" ? dayInfo(parseKey(d), cycles, fc, today)?.phase ?? null : null),
    [cycles, fc, today, mode],
  );

  return (
    <Screen back title="Weather" subtitle="The day’s heat index, air quality and season, and why any of it is here.">
      <div className="space-y-8">
        <section className="rounded-[36px] bg-card p-7 shadow-card">
          <div className="flex items-center justify-between">
            <Overline>Heat index</Overline>
            <Badge tone={c.isFallback ? "warn" : "good"}>{c.isFallback ? "Seasonal estimate" : "Live forecast"}</Badge>
          </div>
          <div className="display tnum mt-3 text-[88px] font-medium leading-[0.9]">
            {Math.round(c.heatIndex)}<span className="text-[40px] align-top text-ink-2">°C</span>
          </div>
          <p className="mt-3 text-[17px] text-ink-2">{heatBand(c.heatIndex)}.</p>
          <div className="mt-7 grid grid-cols-2 gap-4 border-t border-line pt-6">
            <div>
              <Overline>PM2.5</Overline>
              <div className="display tnum mt-1.5 text-[30px] font-medium leading-none">{c.pm25}<span className="ml-1 text-[14px] text-ink-2">µg/m³</span></div>
              <div className="mt-1 text-[13.5px] text-ink-2">{pmBand(c.pm25)}</div>
            </div>
            <div>
              <Overline>Season</Overline>
              <div className="display mt-1.5 text-[26px] font-medium leading-none">{SEASON_LABEL[c.season]}</div>
              <div className="mt-1 text-[13.5px] leading-snug text-ink-2">{SEASON_NOTE[c.season]}</div>
            </div>
          </div>
        </section>

        <section className="rounded-[32px] bg-card p-6 shadow-card">
          <Overline className="mb-5">Last 30 days, with the phases behind</Overline>
          <HeatChart history={climate.history} phaseAt={phaseAt} todayKey={dateKey(today)} />
        </section>

        <Group>
          <Row icon="pin" title={loc.label} subtitle="Used for heat index and air quality" onClick={() => push({ name: "location" })} />
        </Group>

        <section className="rounded-[28px] border border-dashed border-line-strong p-6">
          <Disclosure title="Why this is here">
            Heat is draining, and a suggestion to stay in is kinder than asking her to say no. Elara asks Open-Meteo for a forecast for the district you chose, and nothing else leaves the phone. When it cannot reach it, it shows a seasonal table and says so, because a seasonal average is never presented as a live reading.
          </Disclosure>
        </section>
      </div>
    </Screen>
  );
}
