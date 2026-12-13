# frozen_string_literal: true

require_relative 'test_helper'

# 会社のカレンダー・祝日の一覧・営業時間のテスト（全言語共通の正解表 dates_ext_calendar_*・holidays・hours を全件照合）
class TestDatesCalendar < Minitest::Test
  K = HikariKit::DatesCalendar::Calendar
  H = HikariKit::DatesCalendar::HolidayList
  D = Vectors.method(:date_arg)
  TABLES = %w[dates_ext_calendar_def.tsv dates_ext_calendar_move.tsv dates_ext_calendar_count.tsv
              dates_ext_holidays.tsv dates_ext_hours.tsv].freeze

  FNS = {
    'dates.calendar.normalize' => ->(a, *) { K.normalize(a) },
    'dates.calendar.is_business_day' => ->(a, b, *) { K.business_day?(D[a], b) },
    'dates.calendar.closed_reason' => ->(a, b, *) { K.closed_reason(D[a], b) },
    'dates.calendar.next_business_day' => ->(a, b, *) { K.next_business_day(D[a], b) },
    'dates.calendar.prev_business_day' => ->(a, b, *) { K.prev_business_day(D[a], b) },
    'dates.calendar.add_business_days' => ->(a, b, c, *) { K.add_business_days(D[a], b.to_i, c) },
    'dates.calendar.adjust' => ->(a, b, c, *) { K.adjust(D[a], b.to_i, c) },
    'dates.calendar.count_business_days' => ->(a, b, c, *) { K.count_business_days(D[a], D[b], c) },
    'dates.calendar.list_business_days' => ->(a, b, c, *) { K.list_business_days(D[a], D[b], c) },
    'dates.calendar.list_closed_days' => ->(a, b, c, *) { K.list_closed_days(D[a], D[b], c) },
    'dates.calendar.business_days_in_month' => ->(a, b, c, *) { K.business_days_in_month(a.to_i, b.to_i, c) },
    'dates.calendar.nth_business_day' => ->(a, b, c, d, *) { K.nth_business_day(a.to_i, b.to_i, c.to_i, d) },
    'dates.calendar.last_business_day' => ->(a, b, c, *) { K.last_business_day(a.to_i, b.to_i, c) },
    'dates.calendar.add_business_minutes' => ->(a, b, c, d, *) { K.add_business_minutes(a, b.to_i, c, d) },
    'dates.calendar.business_minutes_between' => ->(a, b, c, d, *) { K.business_minutes_between(a, b, c, d) },
    'dates.holidays.list_year' => ->(a, *) { H.list_year(a.to_i) },
    'dates.holidays.list_range' => ->(a, b, *) { H.list_range(D[a], D[b]) },
    'dates.holidays.next_holiday' => ->(a, *) { [H.next_holiday(D[a])] }
  }.freeze

  def test_all_vectors
    assert_equal 18, FNS.size
    assert_operator Vectors.check_functions(self, TABLES, FNS), :>, 1500
  end

  def test_error_has_where
    e = assert_raises(HikariKit::DatesCalendar::CalendarError) { K.normalize('base=std;yearly=12-29..01-03,13-01') }
    assert_equal :invalid, e.kind
    assert_equal 'yearly:2', e.where
    e = assert_raises(HikariKit::DatesCalendar::CalendarError) { K.normalize('foo=1') }
    assert_equal 'foo', e.where
    e = assert_raises(HikariKit::DatesCalendar::CalendarError) { K.normalize('=1') }
    assert_equal '', e.where
  end

  def test_date_in_date_out
    assert_equal Date.new(2026, 12, 30), K.add_business_days(Date.new(2026, 12, 25), 3, 'base=std')
    assert_nil K.closed_reason(Date.new(2026, 12, 10), 'base=std')
    assert_equal '土曜', K.closed_reason(Date.new(2026, 12, 12), 'base=std')
    assert_equal ['2027-01-01', '元日'], H.next_holiday(Date.new(2026, 12, 9))
  end
end
