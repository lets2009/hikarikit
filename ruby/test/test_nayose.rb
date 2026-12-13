# frozen_string_literal: true

require_relative 'test_helper'

# 全言語共通の正解表（tests/vectors/nayose_*.tsv）で全件照合する
class TestNayose < Minitest::Test
  include VectorAssertions

  N = HikariKit::Nayose

  def inv
    yield.to_s
  rescue N::NayoseError
    '!INVALID'
  end

  def run_table(file, kind)
    ng = []
    rows = Vectors.tsv(file)
    rows.each do |r|
      got = inv { yield r }
      check(ng, r.last, got, "#{kind} #{r.join(' | ')}")
    end
    assert_no_mismatch(ng)
    assert_operator rows.size, :>, 0
    rows.size
  end

  def test_text
    run_table('nayose_text.tsv', 'text') { |r| N.normalize_text(r[0], r[1].to_i) }
  end

  def test_text_table
    run_table('nayose_text_table.tsv', 'text_table') { |r| N.normalize_text(r[0], r[1].to_i) }
  end

  def test_kanji
    run_table('nayose_kanji.tsv', 'kanji') { |r| N.standard_kanji(r[0]) }
  end

  def test_company
    run_table('nayose_company.tsv', 'company') { |r| N.normalize_company(r[0], r[1].to_i, r[2].to_i) }
  end

  def test_company_parts
    ng = []
    rows = Vectors.tsv('nayose_company_parts.tsv')
    rows.each do |r|
      p = N.company_parts(r[0])
      check(ng, "#{r[1]}|#{r[2]}|#{r[3]}", "#{p.type}|#{p.position}|#{p.body}", "parts #{r[0]}")
    end
    assert_no_mismatch(ng)
    assert_operator rows.size, :>, 0
  end

  def test_person
    run_table('nayose_person.tsv', 'person') { |r| N.normalize_person(r[0], r[1].to_i) }
  end

  def test_kana
    run_table('nayose_kana.tsv', 'kana') { |r| N.normalize_kana(r[0], r[1].to_i) }
  end

  def test_address
    run_table('nayose_address.tsv', 'address') { |r| N.normalize_address(r[0], r[1].to_i) }
  end

  def test_invalid_arguments
    assert_raises(N::NayoseError) { N.normalize_text('a', 256) }
    assert_raises(N::NayoseError) { N.normalize_text('a', -1) }
    assert_raises(N::NayoseError) { N.normalize_company('a', 0, 3) }
    assert_kind_of ArgumentError, N::NayoseError.new
  end
end
