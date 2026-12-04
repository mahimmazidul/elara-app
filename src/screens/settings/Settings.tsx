// Settings: a hub. Every row carries the line that says whether it needs
// opening, so most of the time it does not.

import { addDays } from "@/domain/dates";
import { parseKey } from "@/domain/dates";
import medical from "@/content/medical.json";
import { plural } from "@/domain/dates";
import { useToday } from "@/store/hooks";
import { useNav } from "@/store/nav";
import { useStore } from "@/store/useStore";
import { Icon } from "@/ui/Icon";
import { Rise } from "@/ui/motion";
import { Group, Row } from "@/ui/primitives";
import { Screen } from "@/ui/Screen";

export const MODE_SUMMARY = {
  predicting: "Estimating the next period from recorded history",
  hormonal: "Forecast paused: hormonal contraception",
  paused: "Forecast paused: history kept as it is",
} as const;

export default function Settings() {
  const push = useNav((s) => s.push);
  const today = useToday();
  const s = useStore();
  const her = s.preferences.filter((p) => p.source === "her").length;
  const you = s.preferences.length - her;
  const symDays = new Set(s.symptoms.map((x) => x.date)).size;
  const planned = s.reminders.filter((r) => !r.done && parseKey(r.date) >= today && parseKey(r.date) <= addDays(today, 60)).length;
  const n = s.settings.notifications;
  const typesOn = [n.window, n.supplies, n.care, n.climate].filter(Boolean).length;
  const themeText = { system: "Follows the phone", light: "Light", dark: "Dark" }[s.settings.theme];

  return (
    <Screen tabbed title="Settings" subtitle="Everything Elara does, in one place.">
      <div className="space-y-9">
        <Rise i={0}>
          <div className="flex items-start gap-4 rounded-[28px] bg-paper-2 p-5 ring-1 ring-line">
            <div className="grid size-11 shrink-0 place-items-center rounded-full bg-card text-phase-ink shadow-card">
              <Icon name="lock" size={20} />
            </div>
            <div>
              <div className="display text-[19px] font-medium leading-tight">Stays on this phone</div>
              <p className="mt-1 text-[14.5px] leading-snug text-ink-2">
                {plural(s.cycles.length, "period start")} recorded here, in the app’s own storage. The only request Elara makes is a weather forecast for your district.
              </p>
            </div>
          </div>
        </Rise>

        <Rise i={1}>
          <Group label="Her cycle">
            <Row icon="moon" title="Cycle mode" subtitle={MODE_SUMMARY[s.settings.mode]} onClick={() => push({ name: "cycleMode" })} />
            <Row icon="heart" title="Preferences" subtitle={`${her} from her · ${you} from you`} onClick={() => push({ name: "preferences" })} />
            <Row icon="bandage" title="Symptoms" subtitle={symDays ? `Recorded on ${plural(symDays, "day")}` : "Nothing recorded"} onClick={() => push({ name: "symptoms" })} />
            <Row icon="bell" title="Care reminders" subtitle={planned ? `${plural(planned, "plan")} coming up` : "Nothing planned"} onClick={() => push({ name: "reminders" })} />
          </Group>
        </Rise>

        <Rise i={2}>
          <Group label="The app">
            <Row icon="bell" title="Notifications" subtitle={n.enabled ? `On · ${typesOn} of 4 reminders` : "Off"} onClick={() => push({ name: "notifications" })} />
            <Row icon="pin" title="Location" subtitle={s.settings.location.label} onClick={() => push({ name: "location" })} />
            <Row icon="appearance" title="Appearance" subtitle={themeText} onClick={() => push({ name: "appearance" })} />
            <Row icon="book" title="Health information" subtitle={`${medical.length} topics · not personalised · sources dated`} onClick={() => push({ name: "health" })} />
          </Group>
        </Rise>

        <Rise i={3}>
          <Group label="Data">
            <Row icon="shield" title="Privacy and data" subtitle={s.consent ? "Consent recorded · export, restore, delete" : "Consent not recorded"} onClick={() => push({ name: "privacy" })} />
            <Row icon="info" title="About" subtitle="Elara 2.4.5 · open source · AGPL-3.0" onClick={() => push({ name: "about" })} />
          </Group>
        </Rise>
      </div>
    </Screen>
  );
}
