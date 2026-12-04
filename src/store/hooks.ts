import { useEffect, useMemo } from "react";
import { create } from "zustand";
import { dateKey, startOfDay } from "@/domain/dates";
import { loadClimate, fallbackSeries, type ClimateSeries } from "@/domain/climate";
import { forecast, type Forecast } from "@/domain/prediction";
import type { PhaseOrUnknown } from "@/domain/types";
import { useState } from "react";
import { useStore } from "./useStore";

/** Local midnight of today; re-evaluated every 30s so the app rolls over at midnight. */
export function useToday(): Date {
  const [key, setKey] = useState(() => dateKey(new Date()));
  useEffect(() => {
    const id = setInterval(() => setKey((k) => (dateKey(new Date()) === k ? k : dateKey(new Date()))), 30_000);
    return () => clearInterval(id);
  }, []);
  return useMemo(() => startOfDay(new Date()), [key]); // eslint-disable-line react-hooks/exhaustive-deps
}

export function useForecast(): Forecast | null {
  const cycles = useStore((s) => s.cycles);
  const today = useToday();
  return useMemo(() => forecast(cycles, today), [cycles, today]);
}

export function usePhase(): PhaseOrUnknown {
  const mode = useStore((s) => s.settings.mode);
  const fc = useForecast();
  if (mode !== "predicting" || !fc) return "unknown";
  return fc.phase;
}

// ---- climate: shows the seasonal table instantly, upgrades to live data
interface ClimateState { series: ClimateSeries | null; key: string }
const useClimateStore = create<ClimateState>(() => ({ series: null, key: "" }));

export function useClimateLoader() {
  const { lat, lon } = useStore((s) => s.settings.location);
  const today = useToday();
  useEffect(() => {
    let live = true;
    loadClimate(lat, lon, today).then((series) => {
      if (live) useClimateStore.setState({ series, key: `${lat},${lon}` });
    });
    return () => { live = false; };
  }, [lat, lon, today]);
}

export function useClimate(): ClimateSeries {
  const series = useClimateStore((s) => s.series);
  const today = useToday();
  const fb = useMemo(() => fallbackSeries(today), [today]);
  return series ?? fb;
}
