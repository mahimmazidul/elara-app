// Moon phase, nakshatra and a tabular Hijri date, computed from the date
// alone. Ported from the native app: Meeus (ch. 47, largest terms) for the
// Moon, a low-precision Sun, and the Lahiri ayanamsa for the nakshatra.

const rad = (d: number) => (d * Math.PI) / 180;
const norm360 = (d: number) => ((d % 360) + 360) % 360;
const sinD = (d: number) => Math.sin(rad(d));

const julianDate = (d: Date) => d.getTime() / 86400000 + 2440587.5;
const centuries = (jd: number) => (jd - 2451545.0) / 36525.0;

function moonLongitude(jd: number) {
  const t = centuries(jd);
  const lp = norm360(218.3164477 + 481267.88123421 * t - 0.0015786 * t * t + (t * t * t) / 538841);
  const d = norm360(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t + (t * t * t) / 545868);
  const ms = norm360(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t);
  const m = norm360(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t);
  const f = norm360(93.272095 + 483202.0175233 * t - 0.0036539 * t * t);
  const terms: [number, number][] = [
    [6.288774, m], [1.274027, 2 * d - m], [0.658314, 2 * d], [0.213618, 2 * m],
    [-0.185116, ms], [-0.114332, 2 * f], [0.058793, 2 * d - 2 * m],
    [0.057066, 2 * d - ms - m], [0.053322, 2 * d + m], [0.045758, 2 * d - ms],
    [-0.040923, ms - m], [-0.03472, d], [-0.030383, ms + m], [0.015327, 2 * d - 2 * f],
    [-0.012528, m + 2 * f], [0.01098, m - 2 * f], [0.010675, 4 * d - m],
    [0.010034, 3 * m], [0.008548, 4 * d - 2 * m], [-0.007888, 2 * d + ms - m],
    [-0.006766, m + ms],
  ];
  return norm360(lp + terms.reduce((s, [c, a]) => s + c * sinD(a), 0));
}

function sunLongitude(jd: number) {
  const t = centuries(jd);
  const l0 = norm360(280.46646 + 36000.76983 * t + 0.0003032 * t * t);
  const m = norm360(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
  const c =
    (1.914602 - 0.004817 * t - 0.000014 * t * t) * sinD(m) +
    (0.019993 - 0.000101 * t) * sinD(2 * m) +
    0.000289 * sinD(3 * m);
  const omega = 125.04 - 1934.136 * t;
  return norm360(l0 + c - 0.00569 - 0.00478 * sinD(omega));
}

const elongationAt = (d: Date) => {
  const jd = julianDate(d);
  return norm360(moonLongitude(jd) - sunLongitude(jd));
};

const NAMES = [
  "New moon", "Waxing crescent", "First quarter", "Waxing gibbous",
  "Full moon", "Waning gibbous", "Last quarter", "Waning crescent",
];
const NAMES_BN = [
  "অমাবস্যা", "শুক্লপক্ষের সরু চাঁদ", "প্রথম চতুর্থাংশ", "শুক্লপক্ষের প্রায় পূর্ণ চাঁদ",
  "পূর্ণিমা", "কৃষ্ণপক্ষের প্রায় পূর্ণ চাঁদ", "শেষ চতুর্থাংশ", "কৃষ্ণপক্ষের সরু চাঁদ",
];

export interface MoonInfo {
  /** 0 new, 0.5 full, back to 1 */
  fraction: number;
  illumination: number;
  percent: number;
  name: string;
  bangla: string;
  waxing: boolean;
}

/** The moon at local noon of the given day, so a day has one stable answer. */
export function moonOn(date: Date): MoonInfo {
  const noon = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12);
  const e = elongationAt(noon);
  const fraction = e / 360;
  const illumination = (1 - Math.cos(rad(e))) / 2;
  const f = fraction;
  const bucket =
    f < 0.033 || f >= 0.967 ? 0 : f < 0.216 ? 1 : f < 0.284 ? 2 : f < 0.467 ? 3 :
    f < 0.533 ? 4 : f < 0.716 ? 5 : f < 0.784 ? 6 : 7;
  return {
    fraction, illumination, percent: Math.round(illumination * 100),
    name: NAMES[bucket], bangla: NAMES_BN[bucket], waxing: f < 0.5,
  };
}

/** Next new and full moon after a date (day precision). */
export function nextMoons(date: Date): { newMoon: Date; fullMoon: Date } {
  const start = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12);
  let prev = elongationAt(start);
  let newMoon: Date | null = null;
  let fullMoon: Date | null = null;
  for (let h = 3; h <= 24 * 32 && !(newMoon && fullMoon); h += 3) {
    const t = new Date(start.getTime() + h * 3600000);
    const e = elongationAt(t);
    if (!newMoon && e < prev && prev > 300 && e < 60) newMoon = t;
    if (!fullMoon && prev < 180 && e >= 180) fullMoon = t;
    prev = e;
  }
  return { newMoon: newMoon ?? start, fullMoon: fullMoon ?? start };
}

const NAKSHATRAS = [
  "Ashwini", "Bharani", "Krittika", "Rohini", "Mrigashira", "Ardra", "Punarvasu",
  "Pushya", "Ashlesha", "Magha", "Purva Phalguni", "Uttara Phalguni", "Hasta",
  "Chitra", "Swati", "Vishakha", "Anuradha", "Jyeshtha", "Mula", "Purva Ashadha",
  "Uttara Ashadha", "Shravana", "Dhanishta", "Shatabhisha", "Purva Bhadrapada",
  "Uttara Bhadrapada", "Revati",
];

export function nakshatraOn(date: Date) {
  const noon = new Date(date.getFullYear(), date.getMonth(), date.getDate(), 12);
  const jd = julianDate(noon);
  const ayanamsa = 23.85 + 0.013972 * ((jd - 2451545.0) / 365.25);
  const sidereal = norm360(moonLongitude(jd) - ayanamsa);
  const width = 360 / 27;
  const index = Math.min(26, Math.floor(sidereal / width));
  return { name: NAKSHATRAS[index], number: index + 1, progress: (sidereal - index * width) / width };
}

const HIJRI_MONTHS = [
  "Muharram", "Safar", "Rabi' al-awwal", "Rabi' al-thani", "Jumada al-awwal",
  "Jumada al-thani", "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah",
];

/** Tabular (arithmetical) Islamic calendar. Official dates follow sighting and can differ by a day. */
export function hijriOn(date: Date) {
  const y = date.getFullYear();
  const mo = date.getMonth() + 1;
  const d = date.getDate();
  const a = Math.floor((14 - mo) / 12);
  const y2 = y + 4800 - a;
  const m2 = mo + 12 * a - 3;
  const jdn =
    d + Math.floor((153 * m2 + 2) / 5) + 365 * y2 + Math.floor(y2 / 4) -
    Math.floor(y2 / 100) + Math.floor(y2 / 400) - 32045;
  let l = jdn - 1948440 + 10632;
  const n = Math.floor((l - 1) / 10631);
  l = l - 10631 * n + 354;
  const j =
    Math.floor((10985 - l) / 5316) * Math.floor((50 * l) / 17719) +
    Math.floor(l / 5670) * Math.floor((43 * l) / 15238);
  l = l - Math.floor((30 - j) / 15) * Math.floor((17719 * j) / 50) - Math.floor(j / 16) * Math.floor((15238 * j) / 43) + 29;
  const m = Math.floor((24 * l) / 709);
  const day = l - Math.floor((709 * m) / 24);
  const year = 30 * n + j - 30;
  return { day, month: m, year, monthName: HIJRI_MONTHS[m - 1], text: `${day} ${HIJRI_MONTHS[m - 1]} ${year}` };
}
