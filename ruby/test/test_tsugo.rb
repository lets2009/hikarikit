# frozen_string_literal: true

require_relative 'test_helper'

# 全言語共通の正解表（tests/vectors/tsugo_*.tsv）で全件照合する
class TestTsugo < Minitest::Test
  include VectorAssertions

  T = HikariKit::Tsugo

  def inv
    yield.to_s
  rescue T::TsugoError
    '!INVALID'
  end

  # 表の書き方（行 ; 列 |。セルの中の ; | \ は \ で逃がす）で区切る。「\」で始まる 2 文字は 1 つとして扱う。
  def split_esc(s, sep)
    parts = []
    cur = +''
    i = 0
    while i < s.length
      c = s[i]
      if c == '\\' && i + 1 < s.length
        cur << s[i, 2]
        i += 2
      elsif c == sep
        parts << cur
        cur = +''
        i += 1
      else
        cur << c
        i += 1
      end
    end
    parts << cur
  end

  def unesc(s)
    s.gsub(/\\(.)/m) { Regexp.last_match(1) }
  end

  def parse_table(s)
    return [] if s.empty?

    split_esc(s, ';').map { |r| split_esc(r, '|').map { |c| unesc(c) } }
  end

  def fmt(rows)
    rows.map { |r| r.to_list.join('|') }.join(';')
  end

  def run_table(file)
    ng = []
    rows = Vectors.tsv(file)
    rows.each_with_index { |r, n| check(ng, r.last, inv { yield r }, "#{file} ##{n} #{r.first(3).join(' | ')[0, 200]}") }
    assert_no_mismatch(ng)
    assert_operator rows.size, :>, 0
  end

  def test_reconcile
    run_table('tsugo_reconcile.tsv') { |r| fmt(T::Match.reconcile(parse_table(r[0]), parse_table(r[1]), r[2])) }
  end

  def test_summary
    run_table('tsugo_summary.tsv') do |r|
      T::Match.summary(parse_table(r[0]).map { |x| T::MatchRow.new(x[0], 0, 0) })
    end
  end

  def test_find
    run_table('tsugo_find.tsv') do |r|
      amounts = r[0].empty? ? [] : r[0].split('|').map(&:to_i)
      T::Combination.find(amounts, r[1].to_i, r[2]).join('|')
    end
  end

  def test_row
    res = T::Match.reconcile([%w[A 1]], [%w[A 2], %w[B 1]], 'key=1:1;cmp=2:2:amount:0')
    assert_equal [T::MatchRow.new('DIFF', 1, 1, '1'), T::MatchRow.new('RIGHT', 0, 2, '')], res
    assert_equal %w[DIFF 1 1 1], res[0].to_list
  end
end
