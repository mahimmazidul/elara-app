import icon from "./assets/icon.png";

import today from "./assets/shots/today.png";
import todayDark from "./assets/shots/today-dark.png";
import todayMenstrual from "./assets/shots/today-menstrual.png";
import todayFollicular from "./assets/shots/today-follicular.png";
import todayOvulatory from "./assets/shots/today-ovulatory.png";
import todayLuteal from "./assets/shots/today-luteal.png";
import todayAction from "./assets/shots/today-action.png";
import todayActionDark from "./assets/shots/today-action-dark.png";
import todayHormonal from "./assets/shots/today-hormonal-contraception.png";
import todayPausedLoss from "./assets/shots/today-paused-after-loss.png";
import calendar from "./assets/shots/calendar.png";
import calendarDark from "./assets/shots/calendar-dark.png";
import insights from "./assets/shots/insights.png";
import settings from "./assets/shots/settings.png";
import settingsDark from "./assets/shots/settings-dark.png";

export { icon };

export type ScreenDef = { light: string; dark?: string; alt: string };

export const screens = {
  today: {
    light: today,
    dark: todayDark,
    alt: "The Today screen: a phase dial with the estimated phase, the day of the cycle, and a countdown to the next period shown with its margin in days.",
  },
  guidance: {
    light: todayAction,
    dark: todayActionDark,
    alt: "Ways to help: a personal suggestion — have the grey blanket, kept warm ready — labelled 'She said this'.",
  },
  calendar: {
    light: calendar,
    dark: calendarDark,
    alt: "The calendar, coloured by estimated phase, with recorded period starts filled and projected days dashed.",
  },
  insights: {
    light: insights,
    alt: "Insights: average cycle, how steady it is and a forecast score, then a plain-language summary of the last few cycles.",
  },
  settings: {
    light: settings,
    dark: settingsDark,
    alt: "Settings, opening with a card that says the history stays on this phone, then rows for cycle mode, preferences, symptoms and care reminders.",
  },
  hormonal: {
    light: todayHormonal,
    alt: "The Today screen with prediction switched off: a panel explaining that pills, implants, injections and hormonal IUDs stop ovulation, so no date is worked out.",
  },
  paused: {
    light: todayPausedLoss,
    alt: "The Today screen with prediction paused after a loss: the countdown is held quiet, and the logged days, notes and reminders remain.",
  },
} satisfies Record<string, ScreenDef>;

export const phaseScreens: Record<string, ScreenDef> = {
  menstrual: {
    light: todayMenstrual,
    alt: "Today in the menstrual colour sample: an estimated phase, a rose-coloured dial and a countdown with its margin in days. The data is fictional.",
  },
  follicular: {
    light: todayFollicular,
    alt: "Today in the follicular colour sample: an estimated phase, a green dial and a countdown with its margin in days. The data is fictional.",
  },
  ovulatory: {
    light: todayOvulatory,
    alt: "Today in the ovulatory colour sample: an estimated phase, a gold dial and a countdown with its margin in days. The data is fictional.",
  },
  luteal: {
    light: todayLuteal,
    alt: "Today in the luteal colour sample: an estimated phase, a violet dial and a countdown with its margin in days. The data is fictional.",
  },
};
