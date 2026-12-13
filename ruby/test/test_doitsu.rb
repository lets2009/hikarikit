# frozen_string_literal: true

require_relative 'test_helper'

# 全言語共通の正解表（tests/vectors/doitsu_*.tsv）で全件照合する
class TestDoitsu < Minitest::Test
  include VectorAssertions

  D = HikariKit::Doitsu

  def inv
    yield.to_s
  rescue D::DoitsuError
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

  def parse_list(s)
    split_esc(s, '|').map { |c| unesc(c) }
  end

  def parse_table(s)
    return [] if s.empty?

    split_esc(s, ';').map { |r| parse_list(r) }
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

  def test_score_pair
    run_table('doitsu_score_pair.tsv') { |r| D::Score.pair(parse_list(r[0]), parse_list(r[1]), r[2]).to_s }
  end

  def test_cluster_group
    run_table('doitsu_cluster_group.tsv') { |r| fmt(D::Cluster.group(parse_table(r[0]), r[1])) }
  end

  def test_cluster_pairs
    run_table('doitsu_cluster_pairs.tsv') { |r| fmt(D::Cluster.pairs(parse_table(r[0]), r[1])) }
  end

  def test_row
    rows = [%w[a 1], %w[a 1]]
    g = D::Cluster.group(rows, 'fields=1:exact:1')
    assert_equal %w[2 1 1 100 1 100], g[1].to_list
    assert_equal [%w[1 2 100 1:100]], D::Cluster.pairs(rows, 'fields=1:exact:1').map(&:to_list)
  end
end
