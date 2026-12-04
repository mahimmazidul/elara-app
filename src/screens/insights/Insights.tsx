// Insights: what the last few cycles actually did, and how far to trust a
// forecast made from them. Summary first, then the chart, then the method.

import { useMemo } from "react";
import { dateKey, fmtDM, parseKey } from "@/domain/dates";
import { heatBand } from "@/domain/climate";
import { dayInfo, sortedStarts } from "@/domain/prediction";
import { useClimate, useForecast, useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { EstimatorRows, HeatChart, LengthChart, monthLabel } from "@/ui/charts";
import { Badge, Button, Disclosure, EmptyState, Overline } from "@/ui/primitives";
import { Rise } from "@/ui/motion";
import { Screen } from "@/ui/Screen";

function Card({ eyebrow, headline, children, foot }: { eyebrow: string; headline: string; children: React.ReactNode; foot?: React.ReactNode }) {
  return (
    <section className="rounded-[32px] bg-card p-6 shadow-card">
      <Overline>{eyebrow}</Overline>
      <h2 className="display mt-2 text-[24px] font-medium leading-[1.18]">{headline}</h2>
      <div className="mt-6">{children}</div>
      {foot && <div className="mt-6 border-t border-line pt-4">{foot}</div>}
    </section>
  );
}

export default function Insights() {
  const today = useToday();
  const fc = useForecast();
  const cycles = useStore((s) => s.cycles);
  const mode = useStore((s) => s.settings.mode);
  const climate = useClimate();
  const openLog = useNav((s) => s.openLog);

  const starts = useMemo(() => sortedStarts(cycles), [cycles]);
  const phaseAt = useMemo(
    () => (d: string) => (mode === "predicting" ? dayInfo(parseKey(d), cycles, fc, today)?.phase ?? null : null),
    [cycles, fc, today, mode],
  );

  if (!fc || fc.intervals.length < 1 || fc.mean === null || fc.sd === null) {
    return (
      <Screen tabbed title="Insights" subtitle="What the last few cycles actually did.">
        <div className="rounded-[32px] bg-card shadow-card">
          <EmptyState
            icon="insights"
            title="Needs two recorded starts"
            message="Charts appear once there is a full cycle to measure. Log the next period start when it begins."
            action={<Button size="sm" variant="secondary" onClick={() => openLog("period")}>Record a start</Button>}
          />
        </div>
      </Screen>
    );
  }

  const items = fc.intervals.slice(-8).map((days, i, arr) => {
    const idx = starts.length - 1 - (arr.length - i);
    return { days, label: monthLabel(starts[idx].start) };
  });
  const { mean, sd } = { mean: fc.mean, sd: fc.sd };
  const min = Math.min(...fc.intervals);
  const max = Math.max(...fc.intervals);
  const steady = sd < 1.5 ? "Steady" : sd < 3.5 ? "Fairly regular" : "Irregular";
  const ds = fc.estimators.map((e) => e.days);
  const spread = ds.length ? Math.max(...ds) - Math.min(...ds) : 0;
  const headline =
    sd < 1.5
      ? `Steady. Cycles stay within a day or two of ${mean.toFixed(0)} days.`
      : sd < 3.5
        ? `Fairly regular, drifting about ${sd.toFixed(1)} days either way.`
        : `Irregular. Cycles have ranged from ${min} to ${max} days.`;

  return (
    <Screen tabbed title="Insights" subtitle="What the last few cycles actually did.">
      <div className="space-y-6">
        <Rise i={0}>
          <section className="grid grid-cols-3 divide-x divide-line rounded-[32px] bg-card py-6 shadow-card">
            {[
              { v: mean.toFixed(1), u: "days", l: "Average cycle" },
              { v: `±${sd.toFixed(1)}`, u: "days", l: steady },
              { v: `${Math.round(fc.confidence * 100)}`, u: "%", l: "Forecast score" },
            ].map((s) => (
              <div key={s.l} className="px-4 text-center">
                <div className="display tnum text-[34px] font-medium leading-none">
                  {s.v}<span className="ml-0.5 text-[16px] text-ink-2">{s.u}</span>
                </div>
                <div className="mt-2 text-[12.5px] leading-tight text-ink-2">{s.l}</div>
              </div>
            ))}
          </section>
        </Rise>

        <Rise i={1}>
          <Card
            eyebrow="Cycle length"
            headline={headline}
            foot={
              <Disclosure title="How to read this">
                Each dot is one completed cycle. The dashed line is the average and the shaded band is one standard deviation. A steady cycle sits tight around the line.
              </Disclosure>
            }
          >
            <LengthChart items={items} mean={mean} sd={sd} />
          </Card>
        </Rise>

        <Rise i={2}>
          {mode === "predicting" ? (
            <Card
              eyebrow="The estimate"
              headline={`Next period ${fmtDM(fc.nextStart)}, give or take ${fc.windowDays} days.`}
              foot={
                <div className="space-y-3">
                  <div className="flex items-center gap-2"><Badge tone="phase">Score {Math.round(fc.confidence * 100)}%</Badge><Badge>{fc.intervals.length + 1} recorded starts</Badge></div>
                  <Disclosure title="How the prediction was made">
                    Three estimators run on the recorded starts and their average is rounded to a whole day. The window is the spread of every logged interval, never less than two days. The score is a heuristic, not a calibrated probability, and the window is an uncertainty radius, not a confidence interval.
                  </Disclosure>
                </div>
              }
            >
              <p className="-mt-2 mb-6 text-[15px] leading-snug text-ink-2">
                {spread < 0.5
                  ? `The three estimators agree to within ${spread.toFixed(1)} days, so the window can stay narrow.`
                  : `The estimators differ by ${spread.toFixed(1)} days, so the window widens to cover it.`}
              </p>
              <EstimatorRows estimators={fc.estimators} fused={fc.cycleLength} />
            </Card>
          ) : (
            <Card eyebrow="The estimate" headline="The forecast is paused.">
              <p className="text-[15.5px] leading-relaxed text-ink-2">History is kept as it is. Charts above still describe the recorded cycles.</p>
            </Card>
          )}
        </Rise>

        <Rise i={3}>
          <Card
            eyebrow="Around her"
            headline={`Heat index is ${Math.round(climate.today.heatIndex)}°C today. ${heatBand(climate.today.heatIndex)}.`}
            foot={
              <Disclosure title="Why heat, and why with phases">
                Heat index rather than air temperature, because it is what the body feels with humidity. The phases are drawn behind it so you can see whether hot stretches line up with harder days. It is a picture, not a finding.
              </Disclosure>
            }
          >
            <HeatChart history={climate.history} phaseAt={phaseAt} todayKey={dateKey(today)} />
            {climate.today.isFallback && <p className="mt-3 text-[12.5px] text-ink-2">Seasonal estimate. Elara could not reach a forecast for your district.</p>}
          </Card>
        </Rise>

        <p className="px-3 text-center text-[13px] leading-snug text-ink-2">
          Everything here is computed on this phone from the dates she has recorded.
        </p>
      </div>
    </Screen>
  );
}
