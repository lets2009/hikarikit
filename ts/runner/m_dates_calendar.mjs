// 会社のカレンダー・祝日の一覧・営業時間の関数の表（誤りの場所は HikariKitCalendarError の where）
export default function datesCalendar({ CompanyCalendar: K, HolidayList: H }) {
  return {
    'dates.calendar.normalize': ['string', 'string', (c) => K.normalize(c)],
    'dates.calendar.is_business_day': ['date string', 'bool', (d, c) => K.isBusinessDay(d, c)],
    'dates.calendar.closed_reason': ['date string', 'string', (d, c) => K.closedReason(d, c)],
    'dates.calendar.next_business_day': ['date string', 'date', (d, c) => K.nextBusinessDay(d, c)],
    'dates.calendar.prev_business_day': ['date string', 'date', (d, c) => K.prevBusinessDay(d, c)],
    'dates.calendar.add_business_days': ['date int string', 'date', (d, n, c) => K.addBusinessDays(d, n, c)],
    'dates.calendar.adjust': ['date enum string', 'date', (d, m, c) => K.adjust(d, m, c)],
    'dates.calendar.count_business_days': ['date date string', 'int', (a, b, c) => K.countBusinessDays(a, b, c)],
    'dates.calendar.list_business_days': ['date date string', 'list:date', (a, b, c) => K.listBusinessDays(a, b, c)],
    'dates.calendar.list_closed_days': ['date date string', 'table', (a, b, c) => K.listClosedDays(a, b, c)],
    'dates.calendar.business_days_in_month': ['int int string', 'int', (y, m, c) => K.businessDaysInMonth(y, m, c)],
    'dates.calendar.nth_business_day': ['int int int string', 'date', (y, m, n, c) => K.nthBusinessDay(y, m, n, c)],
    'dates.calendar.last_business_day': ['int int string', 'date', (y, m, c) => K.lastBusinessDay(y, m, c)],
    'dates.calendar.add_business_minutes': [
      'string int string string', 'string', (t, n, h, c) => K.addBusinessMinutes(t, n, h, c)],
    'dates.calendar.business_minutes_between': [
      'string string string string', 'int', (a, b, h, c) => K.businessMinutesBetween(a, b, h, c)],
    'dates.holidays.list_year': ['int', 'table', (y) => H.listYear(y)],
    'dates.holidays.list_range': ['date date', 'table', (a, b) => H.listRange(a, b)],
    'dates.holidays.next_holiday': ['date', 'table', (d) => [H.nextHoliday(d)]],
  };
}
