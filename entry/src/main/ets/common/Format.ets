import { intl } from '@kit.LocalizationKit';
import { i18n } from '@kit.LocalizationKit';
import { S } from './Res';

export function systemLocale(): string {
  try {
    return i18n.System.getSystemLocale();
  } catch (e) {
    return 'en-US';
  }
}

/** Format.wholeNumber */
export function wholeNumber(n: number): string {
  try {
    return new intl.NumberFormat(systemLocale(), { maximumFractionDigits: 0 } as intl.NumberOptions).format(n);
  } catch (e) {
    return String(Math.round(n));
  }
}

/** Format.percentage(Int): the integer percent, formatted as a percent in the user's locale. */
export function percentage(percent: number): string {
  try {
    return new intl.NumberFormat(systemLocale(), { style: 'percent', maximumFractionDigits: 0 } as intl.NumberOptions)
      .format(percent / 100);
  } catch (e) {
    return String(percent) + '%';
  }
}

export class Duration {
  time: string = '';
  unit: string = '';
}

/** Format.duration(secondsInUTC:abbreviate:useToGo:) */
export function duration(secondsInUTC: number, abbreviate: boolean, useToGo: boolean = false): Duration {
  const now = Date.now() / 1000;
  let diff = Math.floor(secondsInUTC - now);
  const day = Math.floor(diff / 86400);
  diff -= day * 86400;
  const hour = Math.floor(diff / 3600);
  diff -= hour * 3600;
  const minute = Math.floor(diff / 60);
  const second = diff - minute * 60;
  let str = '';
  if (day > 1) {
    str = S(abbreviate ? 'dates.time_days_abbreviated' : 'dates.time_days', { 'time_count': wholeNumber(day) }, day);
  } else if (day === 1 || hour > 0) {
    const count = day * 24 + hour;
    str = S(abbreviate ? 'dates.time_hours_abbreviated' : 'dates.time_hours', { 'time_count': wholeNumber(count) },
      count);
  } else if (minute > 0 && second >= 0) {
    str = S(abbreviate ? 'dates.time_minutes_abbreviated' : 'dates.time_minutes',
      { 'time_count': wholeNumber(minute) }, minute);
  } else if (second <= 0 || secondsInUTC <= now) {
    str = '0 ' + S('discovery.baseball_card.deadline_units.secs');
  }
  const m = str.replace(/(\d+) */, '$1 ').match(/^([\d.,\s]*\d)\s+(.*)$/);
  const d = new Duration();
  if (m) {
    d.time = m[1];
    d.unit = m[2];
  } else {
    d.time = str;
  }
  if (useToGo) {
    d.unit = S('discovery.baseball_card.time_left_to_go', { 'time_left': d.unit });
  }
  return d;
}

class CountryInfo {
  countryCode: string;
  currencyCode: string;
  symbol: string;
  trailingCode: boolean;

  constructor(c: string, cur: string, sym: string, t: boolean) {
    this.countryCode = c;
    this.currencyCode = cur;
    this.symbol = sym;
    this.trailingCode = t;
  }
}

/** Project.Country.all (launched countries). */
export const COUNTRIES: CountryInfo[] = [
  new CountryInfo('AT', 'EUR', '€', false), new CountryInfo('AU', 'AUD', '$', true),
  new CountryInfo('BE', 'EUR', '€', false), new CountryInfo('CA', 'CAD', '$', true),
  new CountryInfo('CH', 'CHF', 'Fr', true), new CountryInfo('DE', 'EUR', '€', false),
  new CountryInfo('DK', 'DKK', 'kr', true), new CountryInfo('ES', 'EUR', '€', false),
  new CountryInfo('FR', 'EUR', '€', false), new CountryInfo('GB', 'GBP', '£', false),
  new CountryInfo('GR', 'EUR', '€', false), new CountryInfo('HK', 'HKD', '$', true),
  new CountryInfo('IE', 'EUR', '€', false), new CountryInfo('IT', 'EUR', '€', false),
  new CountryInfo('JP', 'JPY', '¥', false), new CountryInfo('LU', 'EUR', '€', false),
  new CountryInfo('MX', 'MXN', '$', true), new CountryInfo('NL', 'EUR', '€', false),
  new CountryInfo('NO', 'NOK', 'kr', true), new CountryInfo('NZ', 'NZD', '$', true),
  new CountryInfo('PL', 'PLN', 'zł', false), new CountryInfo('SE', 'SEK', 'kr', true),
  new CountryInfo('SG', 'SGD', '$', true), new CountryInfo('SI', 'EUR', '€', false),
  new CountryInfo('US', 'USD', '$', true)
];

const NBSP = '\u00a0';

/** currencySymbol(forCurrencyCode:omitCurrencyCode:) with the environment's country "US". */
export function currencySymbol(code: string, omitCurrencyCode: boolean = true): string {
  const country = COUNTRIES.find((c: CountryInfo) => c.currencyCode === code) ??
  COUNTRIES[COUNTRIES.length - 1];
  const needsCode = COUNTRIES.find((c: CountryInfo) => c.symbol === country.symbol)?.trailingCode ?? false;
  if (!needsCode) {
    return country.symbol;
  }
  if (country.countryCode === 'US' && omitCurrencyCode) {
    return country.symbol;
  } else if (country.countryCode === 'SG') {
    return NBSP + 'S' + country.symbol + NBSP;
  } else if (country.symbol === 'kr' || country.symbol === 'Fr') {
    return NBSP + country.currencyCode + NBSP;
  }
  return NBSP + country.countryCode + country.symbol + NBSP;
}

/** Format.currency(_:currencyCode:omitCurrencyCode:) (rounded down, no fraction digits). */
export function currency(amount: number, currencyCode: string, omitCurrencyCode: boolean = true,
  fractionDigits: number = 0): string {
  const sym = currencySymbol(currencyCode, omitCurrencyCode);
  let n = '';
  try {
    const f = Math.pow(10, fractionDigits);
    n = new intl.NumberFormat(systemLocale(), {
      maximumFractionDigits: fractionDigits, minimumFractionDigits: fractionDigits
    } as intl.NumberOptions).format(Math.floor(amount * f) / f);
  } catch (e) {
    n = String(Math.floor(amount));
  }
  return (sym + n).trim();
}

/** Format.date(secondsInUTC:dateStyle: .medium, timeStyle: .none) */
export function mediumDate(seconds: number): string {
  try {
    return new intl.DateTimeFormat(systemLocale(), { dateStyle: 'medium' } as intl.DateTimeOptions)
      .format(new Date(seconds * 1000));
  } catch (e) {
    return new Date(seconds * 1000).toDateString();
  }
}

/** Format.date(secondsInUTC:template: "MMM d, yyyy") */
export function shortDate(seconds: number): string {
  try {
    return new intl.DateTimeFormat(systemLocale(), { month: 'short', day: 'numeric', year: 'numeric' } as
    intl.DateTimeOptions).format(new Date(seconds * 1000));
  } catch (e) {
    return new Date(seconds * 1000).toDateString();
  }
}

/** Format.date(secondsInUTC:dateStyle: .medium, timeStyle: .short) */
export function mediumDateShortTime(seconds: number): string {
  try {
    return new intl.DateTimeFormat(systemLocale(), { dateStyle: 'medium', timeStyle: 'short' } as
    intl.DateTimeOptions).format(new Date(seconds * 1000));
  } catch (e) {
    return new Date(seconds * 1000).toLocaleString();
  }
}

export function parseDate(iso: string | number | undefined): number {
  if (iso === undefined) {
    return 0;
  }
  if (typeof iso === 'number') {
    return iso as number;
  }
  const t = Date.parse(iso as string);
  return isNaN(t) ? parseFloat(iso as string) : t / 1000;
}

/** Format.date(secondsInUTC:template: "MMMMyyyy", timeZone: UTC) */
export function monthYearUTC(seconds: number): string {
  try {
    return new intl.DateTimeFormat(systemLocale(), { month: 'long', year: 'numeric', timeZone: 'UTC' } as
    intl.DateTimeOptions).format(new Date(seconds * 1000));
  } catch (e) {
    return new Date(seconds * 1000).toDateString();
  }
}

/** Format.date(secondsInUTC:template: "MMMM d, yyyy") */
export function longDate(seconds: number): string {
  try {
    return new intl.DateTimeFormat(systemLocale(), { month: 'long', day: 'numeric', year: 'numeric' } as
    intl.DateTimeOptions).format(new Date(seconds * 1000));
  } catch (e) {
    return new Date(seconds * 1000).toDateString();
  }
}
