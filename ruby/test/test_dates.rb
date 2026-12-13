# frozen_string_literal: true

require_relative 'test_helper'

class TestDates < Minitest::Test
  include VectorAssertions

  D = HikariKit::Dates

  def date(s)
    Date.parse(s, true, Date::GREGORIAN)
  end

  def extra(s)
    s.empty? ? [] : s.split(';').map { |t| date(t) }
  end

  def calendar(flags, ex)
    D::BusinessCalendar.of(flags.to_i).with_closed_days(extra(ex))
  end

  def err_kind
    yield.to_s
  rescue D::DateError => e
    e.kind.to_s.upcase
  end

  # 答え。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）
  def ev
    yield
  rescue D::DateError => e
    e.kind.to_s.upcase
  end

  def test_wareki_format
    ng = []
    n = 0
    Vectors.csv('wareki.csv').each do |r|
      d = date(r[0])
      D::Wareki::STYLES.each_with_index do |st, i|
        got = err_kind { D::Wareki.format(d, st) }
        check(ng, r[1 + i], got, "#{r[0]} #{st}")
        n += 1
      end
    end
    assert_operator n, :>, 50
    assert_no_mismatch(ng)
  end

  def test_wareki_parse
    ng = []
    Vectors.csv('wareki_parse.csv').each do |r|
      check(ng, r[1], err_kind { D::Wareki.parse(r[0]) }, "parse [#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_wareki_misc
    assert_equal D::Era::REIWA, D::Wareki.era_of(Date.new(2019, 5, 1))
    assert_equal 1, D::Wareki.era_year(Date.new(2019, 5, 1))
    assert_equal Date.new(1989, 1, 7), D::Wareki.to_date(D::Era::SHOWA, 64, 1, 7)
    assert_equal :invalid, assert_raises(D::DateError) { D::Wareki.to_date(D::Era::SHOWA, 64, 1, 8) }.kind
    assert_equal :parse, assert_raises(D::DateError) { D::Wareki.parse(nil) }.kind
    assert_equal '令和8年12月8日', D::Wareki.format(Date.new(2026, 12, 8))
    assert_equal 5, D::Era::REIWA.code
  end

  def test_holidays_all_days
    expect = {}
    max_year = 0
    Vectors.csv('holidays.csv').each do |r|
      d = date(r[0])
      expect[d] = r[1]
      max_year = [max_year, d.year].max
    end
    ng = []
    days = 0
    d = Date.new(D::Holidays::MIN_YEAR, 1, 1)
    while d.year <= max_year
      e = expect[d]
      g = D::Holidays.name_of(d)
      ng << "#{d} 期待=#{e.inspect} 結果=#{g.inspect}" if e != g
      ng << "#{d} holiday?" if D::Holidays.holiday?(d) != !e.nil?
      days += 1
      d += 1
    end
    assert_operator days, :>, 26_000
    assert_no_mismatch(ng)
  end

  def test_holidays_range
    assert_equal :range, assert_raises(D::DateError) { D::Holidays.name_of(Date.new(1954, 12, 31)) }.kind
    assert_raises(D::DateError) { D::Holidays.holiday?(Date.new(2100, 1, 1)) }
  end

  def test_holidays_forecast
    (2028..D::Holidays::MAX_YEAR).each do |y|
      cnt = (Date.new(y, 1, 1)..Date.new(y, 12, 31)).count { |d| D::Holidays.holiday?(d) }
      assert_includes 16..22, cnt, "#{y} 年 #{cnt}"
    end
    assert_equal '成人の日', D::Holidays.name_of(Date.new(2028, 1, 10))
    assert_equal '休日', D::Holidays.name_of(Date.new(2032, 9, 21))
  end

  def test_business_day
    ng = []
    Vectors.csv('bd_is.csv').each do |r|
      got = ev { calendar(r[1], r[2]).business_day?(date(r[0])) }
      got = got ? 1 : 0 unless got.is_a?(String)
      check(ng, r[3], got, "is #{r[0]} flags=#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_add_business_days
    ng = []
    Vectors.csv('bd_add.csv').each do |r|
      got = ev { calendar(r[2], r[3]).add_business_days(date(r[0]), r[1].to_i) }
      check(ng, r[4], got, "add #{r[0]} n=#{r[1]} flags=#{r[2]}")
    end
    assert_no_mismatch(ng)
  end

  def test_adjust
    ng = []
    Vectors.csv('bd_adjust.csv').each do |r|
      got = ev { calendar(r[2], r[3]).adjust(date(r[0]), D::Adjust.of_code(r[1].to_i)) }
      check(ng, r[4], got, "adjust #{r[0]} mode=#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_count
    ng = []
    Vectors.csv('bd_count.csv').each do |r|
      got = ev { calendar(r[2], r[3]).count_business_days(date(r[0]), date(r[1])) }
      check(ng, r[4], got, "count #{r[0]}〜#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_payment
    ng = []
    Vectors.csv('payment.csv').each do |r|
      got = ev do
        calendar(r[5], r[6]).payment_date(date(r[0]), r[1].to_i, r[2].to_i, r[3].to_i, D::Adjust.of_code(r[4].to_i))
      end
      check(ng, r[7], got, "payment #{r.join(',')}")
    end
    assert_no_mismatch(ng)
  end

  def test_nth
    ng = []
    Vectors.csv('bd_nth.csv').each do |r|
      got = err_kind { calendar(r[3], r[4]).nth_business_day_of_month(r[0].to_i, r[1].to_i, r[2].to_i) }
      check(ng, r[5], got, "nth #{r[0]}-#{r[1]} n=#{r[2]} flags=#{r[3]}")
    end
    assert_no_mismatch(ng)
    assert_equal Date.new(2026, 12, 28), D::BusinessCalendar::GOVERNMENT.last_business_day_of_month(2026, 12)
    assert_equal Date.new(2027, 1, 4), D::BusinessCalendar::GOVERNMENT.first_business_day_of_month(2027, 1)
  end

  def test_calendar_errors
    assert_equal :range, assert_raises(D::DateError) { D::BusinessCalendar::STANDARD.business_day?(Date.new(2100, 1, 4)) }.kind
    assert D::BusinessCalendar.of(0).business_day?(Date.new(2100, 1, 4))
    assert_raises(D::DateError) { D::BusinessCalendar::STANDARD.add_business_days(Date.new(2099, 12, 30), 5) }
    assert_raises(D::DateError) { D::Adjust.of_code(9) }
    assert_raises(D::DateError) do
      D::BusinessCalendar::STANDARD.payment_date(Date.new(2026, 1, 1), -1, 1, 0, D::Adjust::NONE)
    end
    # 毎日休み → 無限ループせず :invalid
    all = (Date.new(2026, 1, 1)..Date.new(2026, 12, 31)).to_a << Date.new(2027, 1, 1)
    e = assert_raises(D::DateError) do
      D::BusinessCalendar.of(0).with_closed_days(all).add_business_days(Date.new(2025, 12, 31), 1)
    end
    assert_equal :invalid, e.kind
  end

  def test_ages
    Vectors.csv('age.csv').each do |r|
      assert_equal r[2].to_i, D::Ages.age(date(r[0]), date(r[1])), "#{r[0]} #{r[1]}"
    end
    assert_raises(D::DateError) { D::Ages.age(Date.new(2026, 12, 9), Date.new(2026, 12, 8)) }
  end

  def test_school_entry
    Vectors.csv('school_entry.csv').each do |r|
      assert_equal r[1].to_i, D::Ages.school_entry_year(date(r[0])), r[0]
    end
  end

  # 春分・秋分の整数計算が、浮動小数点の式と全年で同じ結果になること
  def test_equinox_matches_float_formula
    (1955..2099).each do |y|
      v = y <= 1979 ? (20.8357 + 0.242194 * (y - 1980) - ((y - 1983).fdiv(4)).truncate).to_i : (20.8431 + 0.242194 * (y - 1980) - ((y - 1980).fdiv(4)).truncate).to_i
      a = y <= 1979 ? (23.2588 + 0.242194 * (y - 1980) - ((y - 1983).fdiv(4)).truncate).to_i : (23.2488 + 0.242194 * (y - 1980) - ((y - 1980).fdiv(4)).truncate).to_i
      assert_equal v, D::Holidays.vernal_equinox(y), "春分 #{y}"
      assert_equal a, D::Holidays.autumnal_equinox(y), "秋分 #{y}"
    end
  end
end
