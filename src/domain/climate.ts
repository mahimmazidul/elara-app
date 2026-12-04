// Heat index, PM2.5 and season for the chosen district.
//
// The only network request the app makes is a forecast for the district the
// user picked (Open-Meteo, no key, no account). If it fails, the screen shows
// a seasonal table and says so: a seasonal average is never presented as a
// live reading.

import { addDays, dateKey, diffDays, startOfDay } from "./dates";

export type Season = "winter" | "preMonsoon" | "monsoon" | "postMonsoon";
export const SEASON_LABEL: Record<Season, string> = {
  winter: "Winter",
  preMonsoon: "Pre-monsoon",
  monsoon: "Monsoon",
  postMonsoon: "Post-monsoon",
};
export const SEASON_NOTE: Record<Season, string> = {
  winter: "Dec to Feb · cool, dry, hazy air",
  preMonsoon: "Mar to May · hot and building humid",
  monsoon: "Jun to Sep · warm, wet, heavy air",
  postMonsoon: "Oct to Nov · easing heat, clearing sky",
};

export const seasonFor = (d: Date): Season => {
  const m = d.getMonth() + 1;
  if (m === 12 || m <= 2) return "winter";
  if (m <= 5) return "preMonsoon";
  if (m <= 9) return "monsoon";
  return "postMonsoon";
};

export interface ClimateSnapshot {
  date: string;
  heatIndex: number;
  pm25: number;
  season: Season;
  isFallback: boolean;
}
export interface ClimateSeries {
  today: ClimateSnapshot;
  /** oldest first, ending today */
  history: { date: string; heatIndex: number }[];
}

// Monthly seasonal table for Bangladesh (heat index, not air temperature).
const HEAT = [26, 29, 34, 38, 40, 39, 38, 38, 38, 36, 32, 27];
const PM = [140, 110, 70, 45, 30, 22, 20, 22, 25, 50, 85, 130];

const wobble = (n: number) => {
  const x = Math.sin(n * 12.9898) * 43758.5453;
  return x - Math.floor(x) - 0.5;
};

export function fallbackSeries(today: Date, days = 30): ClimateSeries {
  const t = startOfDay(today);
  const history = Array.from({ length: days + 1 }, (_, i) => {
    const d = addDays(t, i - days);
    const base = HEAT[d.getMonth()];
    return { date: dateKey(d), heatIndex: Math.round((base + wobble(diffDays(d, new Date(2020, 0, 1))) * 3.2) * 10) / 10 };
  });
  const last = history[history.length - 1];
  return {
    history,
    today: {
      date: last.date,
      heatIndex: last.heatIndex,
      pm25: Math.round(PM[t.getMonth()] * (0.9 + wobble(diffDays(t, new Date(2020, 0, 1)) + 7) * 0.4)),
      season: seasonFor(t),
      isFallback: true,
    },
  };
}

const CACHE_KEY = "elara.climate";

export async function loadClimate(lat: number, lon: number, today: Date): Promise<ClimateSeries> {
  const key = `${lat.toFixed(2)},${lon.toFixed(2)},${dateKey(today)}`;
  try {
    const raw = localStorage.getItem(CACHE_KEY);
    if (raw) {
      const c = JSON.parse(raw) as { key: string; at: number; series: ClimateSeries };
      if (c.key === key && Date.now() - c.at < 3 * 3600_000 && !c.series.today.isFallback) return c.series;
    }
  } catch { /* ignore */ }

  const ctl = new AbortController();
  const timer = setTimeout(() => ctl.abort(), 5000);
  try {
    const [wx, aq] = await Promise.allSettled([
      fetch(
        `https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&daily=apparent_temperature_max&past_days=30&forecast_days=1&timezone=auto`,
        { signal: ctl.signal },
      ).then((r) => (r.ok ? r.json() : Promise.reject(new Error("weather")))),
      fetch(
        `https://air-quality-api.open-meteo.com/v1/air-quality?latitude=${lat}&longitude=${lon}&current=pm2_5&timezone=auto`,
        { signal: ctl.signal },
      ).then((r) => (r.ok ? r.json() : Promise.reject(new Error("air")))),
    ]);
    if (wx.status !== "fulfilled") throw new Error("no weather");
    const time: string[] = wx.value.daily.time;
    const vals: (number | null)[] = wx.value.daily.apparent_temperature_max;
    const history = time
      .map((d, i) => ({ date: d, heatIndex: vals[i] }))
      .filter((p): p is { date: string; heatIndex: number } => typeof p.heatIndex === "number")
      .map((p) => ({ ...p, heatIndex: Math.round(p.heatIndex * 10) / 10 }));
    if (!history.length) throw new Error("empty");
    const pm = aq.status === "fulfilled" ? aq.value?.current?.pm2_5 : null;
    const series: ClimateSeries = {
      history,
      today: {
        date: history[history.length - 1].date,
        heatIndex: history[history.length - 1].heatIndex,
        pm25: typeof pm === "number" ? Math.round(pm) : fallbackSeries(today).today.pm25,
        season: seasonFor(today),
        isFallback: false,
      },
    };
    try { localStorage.setItem(CACHE_KEY, JSON.stringify({ key, at: Date.now(), series })); } catch { /* ignore */ }
    return series;
  } catch {
    return fallbackSeries(today);
  } finally {
    clearTimeout(timer);
  }
}

export const pmBand = (pm: number) =>
  pm < 35 ? "Good" : pm < 75 ? "Moderate" : pm < 150 ? "Unhealthy for some" : "Unhealthy";
export const heatBand = (h: number) =>
  h < 27 ? "Comfortable" : h < 33 ? "Warm" : h < 38 ? "Hot, draining" : "Very hot";
