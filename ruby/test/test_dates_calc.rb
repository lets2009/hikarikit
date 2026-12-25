# frozen_string_literal: true

require_relative 'test_helper'

# 日付の計算モジュールのテスト（全言語共通の正解表 dates_ext_calc_*.tsv を、全関数・全件で照合）
class TestDatesCalc < Minitest::Test
  C = HikariKit::DatesCalc::DateCalc
  D = Vectors.method(:date_arg)
  TABLES = %w[weekday add diff month week fiscal period era].map { |n| "dates_ext_calc_#{n}.tsv" }.freeze

  FNS = {
    'dates.calc.weekday' => ->(a, b, *) { C.weekday(D[a], b.to_i) },
    'dates.calc.weekday_name' => ->(a, b, *) { C.weekday_name(D[a], b.to_i) },
    'dates.calc.is_weekend' => ->(a, *) { C.weekend?(D[a]) },
    'dates.calc.next_weekday' => ->(a, b, c, *) { C.next_weekday(D[a], b.to_i, c == 'true') },
    'dates.calc.prev_weekday' => ->(a, b, c, *) { C.prev_weekday(D[a], b.to_i, c == 'true') },
    'dates.calc.nth_weekday' => ->(a, b, c, d, *) { C.nth_weekday(a.to_i, b.to_i, c.to_i, d.to_i) },
    'dates.calc.add_days' => ->(a, b, *) { C.add_days(D[a], b.to_i) },
    'dates.calc.add_weeks' => ->(a, b, *) { C.add_weeks(D[a], b.to_i) },
    'dates.calc.add_months' => ->(a, b, c, *) { C.add_months(D[a], b.to_i, c.to_i) },
    'dates.calc.add_years' => ->(a, b, c, *) { C.add_years(D[a], b.to_i, c.to_i) },
    'dates.calc.add_ymd' => ->(a, b, c, d, e) { C.add_ymd(D[a], b.to_i, c.to_i, d.to_i, e.to_i) },
    'dates.calc.diff_days' => ->(a, b, *) { C.diff_days(D[a], D[b]) },
    'dates.calc.diff_weeks' => ->(a, b, *) { C.diff_weeks(D[a], D[b]) },
    'dates.calc.diff_months' => ->(a, b, *) { C.diff_months(D[a], D[b]) },
    'dates.calc.diff_years' => ->(a, b, *) { C.diff_years(D[a], D[b]) },
    'dates.calc.diff_ymd' => ->(a, b, *) { C.diff_ymd(D[a], D[b]) },
    'dates.calc.first_of_month' => ->(a, *) { C.first_of_month(D[a]) },
    'dates.calc.end_of_month' => ->(a, *) { C.end_of_month(D[a]) },
    'dates.calc.days_in_month' => ->(a, b, *) { C.days_in_month(a.to_i, b.to_i) },
    'dates.calc.is_leap_year' => ->(a, *) { C.leap_year?(a.to_i) },
    'dates.calc.day_of_year' => ->(a, *) { C.day_of_year(D[a]) },
    'dates.calc.add_year_month' => ->(a, b, *) { C.add_year_month(a, b.to_i) },
    'dates.calc.diff_year_month' => ->(a, b, *) { C.diff_year_month(a, b) },
    'dates.calc.list_year_months' => ->(a, b, *) { C.list_year_months(a, b) },
    'dates.calc.week_start' => ->(a, b, *) { C.week_start(D[a], b.to_i) },
    'dates.calc.week_end' => ->(a, b, *) { C.week_end(D[a], b.to_i) },
    'dates.calc.iso_week' => ->(a, *) { C.iso_week(D[a]) },
    'dates.calc.iso_week_year' => ->(a, *) { C.iso_week_year(D[a]) },
    'dates.calc.week_of_month' => ->(a, b, *) { C.week_of_month(D[a], b.to_i) },
    'dates.calc.fiscal_year' => ->(a, b, *) { C.fiscal_year(D[a], b.to_i) },
    'dates.calc.fiscal_year_start' => ->(a, b, *) { C.fiscal_year_start(a.to_i, b.to_i) },
    'dates.calc.fiscal_year_end' => ->(a, b, *) { C.fiscal_year_end(a.to_i, b.to_i) },
    'dates.calc.fiscal_quarter' => ->(a, b, *) { C.fiscal_quarter(D[a], b.to_i) },
    'dates.calc.quarter_start' => ->(a, b, *) { C.quarter_start(D[a], b.to_i) },
    'dates.calc.quarter_end' => ->(a, b, *) { C.quarter_end(D[a], b.to_i) },
    'dates.calc.fiscal_half' => ->(a, b, *) { C.fiscal_half(D[a], b.to_i) },
    'dates.calc.overlaps' => ->(a, b, c, d, *) { C.overlaps?(D[a], D[b], D[c], D[d]) },
    'dates.calc.overlap_days' => ->(a, b, c, d, *) { C.overlap_days(D[a], D[b], D[c], D[d]) },
    'dates.calc.list_days' => ->(a, b, c, *) { C.list_days(D[a], D[b], c.to_i) },
    'dates.calc.is_valid_date' => ->(a, *) { C.valid_date?(a) },
    'dates.wareki.era_of' => ->(a, *) { C.era_of(D[a]) },
    'dates.wareki.era_year' => ->(a, *) { C.era_year(D[a]) },
    'dates.wareki.eras' => ->(*) { C.eras },
    'dates.wareki.to_seireki' => ->(a, b, *) { C.to_seireki(a, b.to_i) },
    'dates.wareki.year_from_code' => ->(a, b, *) { C.year_from_code(a, b.to_i) },
    'dates.wareki.from_code' => ->(a, b, *) { C.from_code(a, b.to_i) },
    'dates.wareki.to_code' => ->(a, b, *) { C.to_code(D[a], b.to_i) },
    'dates.wareki.code_to_ymd' => ->(a, b, *) { C.code_to_ymd(a, b.to_i) },
    'dates.wareki.ymd_to_code' => ->(a, b, *) { C.ymd_to_code(a, b.to_i) },
    'dates.wareki.format_with_rule' => ->(a, b, c, *) { C.format_with_rule(D[a], b.to_i, c.to_i) },
    'dates.calc.eto_of_year' => ->(a, *) { C.eto_of_year(a.to_i) },
    'dates.calc.eto_of_day' => ->(a, *) { C.eto_of_day(D[a]) },
    'dates.ages.school_grade' => ->(a, b, *) { C.school_grade(D[a], D[b]) }
  }.freeze

  def test_all_vectors
    assert_equal 53, FNS.size
    n = Vectors.check_functions(self, TABLES, FNS)
    assert_operator n, :>, 4000
  end

  def test_date_in_date_out
    assert_equal Date.new(2026, 2, 28), C.add_months(Date.new(2026, 1, 31), 1)
    assert_equal Date.new(2026, 3, 3), C.add_months(Date.new(2026, 1, 31), 1, C::END_OVERFLOW)
    assert_equal '令和', C.era_of(Date.new(2019, 5, 1))
    assert_equal 2026, C.fiscal_year(Date.new(2027, 3, 31))
  end

  def test_independent_of_calendar_reform
    # 暦の改革（Date::ITALY）をまたぐ古い日付でも、先発グレゴリオ暦で計算する
    old = Date.new(1500, 3, 1) # 既定の暦（ユリウス暦）で作った日付
    assert_equal old.jd - HikariKit::DatesCalc::Core::JDN_OFFSET, HikariKit::DatesCalc::Core.ord_of(old)
    assert_equal Date.new(1, 1, 1, Date::GREGORIAN), C.add_days(Date.new(1, 1, 2, Date::GREGORIAN), -1)
    assert_equal 1, C.weekday(Date.new(1, 1, 1, Date::GREGORIAN))
    assert_equal Date.new(9999, 12, 31, Date::GREGORIAN), C.add_days(Date.new(9999, 12, 30, Date::GREGORIAN), 1)
  end

  def test_errors
    e = assert_raises(HikariKit::Dates::DateError) { C.add_days(Date.new(9999, 12, 31, Date::GREGORIAN), 1) }
    assert_equal :range, e.kind
    e = assert_raises(HikariKit::Dates::DateError) { C.weekday(Date.new(2026, 1, 1), 2) }
    assert_equal :invalid, e.kind
    e = assert_raises(HikariKit::Dates::DateError) { C.weekday('2026-01-01') }
    assert_equal :invalid, e.kind
  end
end
