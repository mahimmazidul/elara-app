// Calendar-day helpers. Dates are handled as local calendar days; they are
// stored as "yyyy-mm-dd" keys so nothing depends on a time zone.

export const MONTHS = [
  "January", "February", "March", "April", "May", "June",
  "July", "August", "September", "October", "November", "December",
];
export const MONTHS_SHORT = MONTHS.map((m) => m.slice(0, 3));
export const WEEKDAYS = [
  "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
];

const p2 = (n: number) => String(n).padStart(2, "0");

export const dateKey = (d: Date) =>
  `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())}`;

export const parseKey = (k: string) => {
  const [y, m, d] = k.slice(0, 10).split("-").map(Number);
  return new Date(y, m - 1, d);
};

export const startOfDay = (d: Date) =>
  new Date(d.getFullYear(), d.getMonth(), d.getDate());

export const addDays = (d: Date, n: number) =>
  new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);

/** Whole days from b to a (a - b). Uses UTC so daylight saving never skews it. */
export const diffDays = (a: Date, b: Date) =>
  Math.round(
    (Date.UTC(a.getFullYear(), a.getMonth(), a.getDate()) -
      Date.UTC(b.getFullYear(), b.getMonth(), b.getDate())) /
      86400000,
  );

export const sameDay = (a: Date, b: Date) => diffDays(a, b) === 0;

export const fmtLong = (d: Date) =>
  `${d.getDate()} ${MONTHS[d.getMonth()]} ${d.getFullYear()}`;
export const fmtShort = (d: Date) =>
  `${d.getDate()} ${MONTHS_SHORT[d.getMonth()]} ${d.getFullYear()}`;
export const fmtDM = (d: Date) => `${d.getDate()} ${MONTHS_SHORT[d.getMonth()]}`;
export const fmtWeekday = (d: Date) => WEEKDAYS[d.getDay()];
export const fmtMonthYear = (d: Date) => `${MONTHS[d.getMonth()]} ${d.getFullYear()}`;

/** "Today", "Yesterday", "Tomorrow", otherwise "Wed 4 Nov". */
export const fmtRelative = (d: Date, today: Date) => {
  const n = diffDays(d, today);
  if (n === 0) return "Today";
  if (n === -1) return "Yesterday";
  if (n === 1) return "Tomorrow";
  return `${fmtWeekday(d).slice(0, 3)} ${fmtDM(d)}`;
};

export const plural = (n: number, one: string, many = one + "s") =>
  `${n} ${n === 1 ? one : many}`;
