// Moon, Hijri and nakshatra: reference calendars, computed from the date.
// Kept apart from the cycle estimate on purpose; nothing here changes it.

import { addDays, fmtDM, fmtWeekday } from "@/domain/dates";
import { hijriOn, moonOn, nakshatraOn, nextMoons } from "@/domain/moon";
import { useToday } from "@/store/hooks";
import { MoonGlyph } from "@/ui/MoonGlyph";
import { Disclosure, Group, Overline, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

const STARS: [number, number, number][] = [
  [12, 18, 1.2], [28, 62, 0.9], [44, 12, 1.4], [70, 34, 1], [88, 14, 1.3], [94, 70, 0.9],
  [8, 80, 1], [58, 86, 1.1], [80, 90, 0.8], [20, 40, 0.8], [66, 8, 0.8], [36, 76, 0.7],
];

export default function MoonPage() {
  const today = useToday();
  const moon = moonOn(today);
  const hijri = hijriOn(today);
  const nak = nakshatraOn(today);
  const next = nextMoons(today);
  const week = Array.from({ length: 7 }, (_, i) => addDays(today, i));

  return (
    <Screen
      back
      title="Moon and calendars"
      subtitle="Computed on this phone from the date. Reference information, kept separate from the cycle estimate."
    >
      <div className="space-y-9">
        <section className="grain relative isolate overflow-hidden rounded-[36px] bg-[var(--night)] px-6 pb-8 pt-10 text-center text-[var(--moonlight)] shadow-lift">
          <svg aria-hidden className="absolute inset-0 h-full w-full opacity-60" preserveAspectRatio="none" viewBox="0 0 100 100">
            {STARS.map(([x, y, r], i) => (
              <circle key={i} cx={x} cy={y} r={r * 0.45} fill="currentColor" opacity={0.35 + (i % 3) * 0.2} />
            ))}
          </svg>
          <div className="relative">
            <div className="mx-auto w-fit drop-shadow-[0_0_28px_rgb(246_239_230/0.28)]">
              <MoonGlyph fraction={moon.fraction} size={136} />
            </div>
            <h2 className="display mt-6 text-[34px] font-medium leading-none">{moon.name}</h2>
            <p lang="bn" className="mt-2 text-[16px] opacity-70">{moon.bangla}</p>
            <p className="tnum mt-4 text-[14.5px] opacity-80">{moon.percent}% illuminated</p>
          </div>
        </section>

        <section>
          <Overline className="mb-3 px-1.5">This week</Overline>
          <div className="grid grid-cols-7 gap-1 rounded-[28px] bg-card px-2 py-4 shadow-card">
            {week.map((d, i) => {
              const m = moonOn(d);
              return (
                <div key={i} className="flex flex-col items-center gap-2">
                  <span className="text-[11.5px] font-medium uppercase text-ink-2">{fmtWeekday(d).slice(0, 2)}</span>
                  <MoonGlyph solid fraction={m.fraction} size={28} />
                  <span className={i === 0 ? "tnum text-[13.5px] font-semibold text-phase-ink" : "tnum text-[13.5px] text-ink-2"}>{d.getDate()}</span>
                </div>
              );
            })}
          </div>
        </section>

        <Group label="Today, three ways">
          <Row icon="moon" title={hijri.text} subtitle="Hijri, tabular" />
          <Row icon="spark" title={nak.name} subtitle={`Nakshatra ${nak.number} of 27 · ${Math.round(nak.progress * 100)}% through`} />
          <Row icon="moon" title={`Full moon ${fmtDM(next.fullMoon)}`} subtitle={`New moon ${fmtDM(next.newMoon)}`} />
        </Group>

        <section className="space-y-4 rounded-[28px] bg-card p-6 shadow-card">
          <div className="display text-[20px] font-medium">What each one is</div>
          <Disclosure title="Moon">
            The astronomical phase, worked out from an ephemeris. This is the geometric moon, while the lunar month in Bangladesh begins at sighting, so the two can be a day apart.
          </Disclosure>
          <div className="h-px bg-line" />
          <Disclosure title="Hijri">
            The tabular Islamic calendar, computed arithmetically. Official dates in Bangladesh are set by moon sighting and can differ by a day, so this shows the computed date.
          </Disclosure>
          <div className="h-px bg-line" />
          <Disclosure title="Nakshatra">
            The lunar mansion of the Vedic calendar, from the same ephemeris. Shown because a good part of the app’s audience reads it, even though it does not change the estimate.
          </Disclosure>
        </section>

        <p className="px-3 text-center text-[13px] leading-snug text-ink-2">
          Nothing on this page changes what Today says about the cycle. It is calendar arithmetic, shown for information.
        </p>
      </div>
    </Screen>
  );
}
