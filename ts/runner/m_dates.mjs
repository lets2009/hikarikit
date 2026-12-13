// 日付モジュールの関数の表
import { enumOf } from './values.mjs';

export default function dates(lib) {
  const { Ages, BusinessCalendar, Holidays, Wareki, adjustOfCode } = lib;
  const styles = ['KANJI', 'KANJI_NUM', 'ALPHA', 'ALPHA_PAD'].map((s, i) => [i, s]);
  const cal = (flags, closed) => BusinessCalendar.of(flags).withClosedDays(closed);
  return {
    'dates.wareki.format': ['date enum', 'string', (d, s) => Wareki.format(d, enumOf(styles, s))],
    'dates.wareki.parse': ['string', 'date', (t) => Wareki.parse(t)],
    'dates.holidays.name_of': ['date', 'string', (d) => Holidays.nameOf(d)],
    'dates.holidays.is_holiday': ['date', 'bool', (d) => Holidays.isHoliday(d)],
    'dates.business_calendar.is_business_day': [
      'date int list:date', 'bool', (d, f, c) => cal(f, c).isBusinessDay(d)],
    'dates.business_calendar.add_business_days': [
      'date int int list:date', 'date', (d, n, f, c) => cal(f, c).addBusinessDays(d, n)],
    'dates.business_calendar.adjust': [
      'date enum int list:date', 'date', (d, m, f, c) => cal(f, c).adjust(d, adjustOfCode(m))],
    'dates.business_calendar.count_business_days': [
      'date date int list:date', 'int', (a, b, f, c) => cal(f, c).countBusinessDays(a, b)],
    'dates.business_calendar.payment_date': [
      'date int int int enum int list:date', 'date',
      (d, cl, ma, pd, m, f, c) => cal(f, c).paymentDate(d, cl, ma, pd, adjustOfCode(m))],
    'dates.business_calendar.nth_business_day_of_month': [
      'int int int int list:date', 'date', (y, m, n, f, c) => cal(f, c).nthBusinessDayOfMonth(y, m, n)],
    'dates.ages.age': ['date date', 'int', (b, o) => Ages.age(b, o)],
    'dates.ages.school_entry_year': ['date', 'int', (b) => Ages.schoolEntryYear(b)],
  };
}
