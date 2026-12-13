# frozen_string_literal: true

require_relative 'test_helper'

# 日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を全件照合）
class TestDatesText < Minitest::Test
  T = HikariKit::DatesText::DateText
  D = Vectors.method(:date_arg)
  TABLES = %w[dates_ext_text_parse.tsv dates_ext_text_format.tsv].freeze

  FNS = {
    'dates.text.parse_date' => ->(a, *) { T.parse_date(a) },
    'dates.text.format_date' => ->(a, b, *) { T.format_date(D[a], b) },
    'dates.text.format_range' => ->(a, b, c, *) { T.format_range(D[a], D[b], c.to_i) },
    'dates.text.parse_year_month' => ->(a, *) { T.parse_year_month(a) },
    'dates.text.format_year_month' => ->(a, b, *) { T.format_year_month(a, b.to_i) }
  }.freeze

  def test_all_vectors
    assert_equal 5, FNS.size
    assert_operator Vectors.check_functions(self, TABLES, FNS), :>, 800
  end

  def test_parse_returns_date
    assert_equal Date.new(2026, 1, 5), T.parse_date('令和8年1月5日（月）')
    assert_equal Date.new(2019, 5, 1), T.parse_date('令和元年5月1日')
  end

  def test_error_kinds
    { '1/5' => :parse, '2026/2/30' => :invalid, '2026年1月5日(火)' => :invalid, '平成32年1月1日' => :invalid }.each do |text, kind|
      e = assert_raises(HikariKit::Dates::DateError, text) { T.parse_date(text) }
      assert_equal kind, e.kind, text
    end
  end

  def test_format
    assert_equal '令和8年12月10日(木)', T.format_date(Date.new(2026, 12, 10), 'ggge年m月d日(aaa)')
    assert_equal '2026年4月1日〜30日', T.format_range(Date.new(2026, 4, 1), Date.new(2026, 4, 30), T::RANGE_SEIREKI_SHORT)
  end
end
