# frozen_string_literal: true

require_relative 'test_helper'

# 全言語共通の正解表（tests/vectors/money_*.tsv）で照合する
class TestMoney < Minitest::Test
  include VectorAssertions

  M = HikariKit::Money
  R = M::Rounding
  T = M::Tax
  K = M::KanjiNumbers

  def inv
    yield.to_s
  rescue M::MoneyError
    '!INVALID'
  end

  def test_round
    ng = []
    rows = Vectors.tsv('money_round.tsv')
    rows.each do |r|
      4.times do |m|
        mode = R.of_code(m)
        check(ng, r[2 + m], inv { T.round(r[0].to_i, r[1].to_i, mode) }, "round #{r[0]}/#{r[1]} #{mode}")
      end
    end
    assert_operator rows.size, :>, 20
    assert_no_mismatch(ng)
  end

  def test_tax_of_net
    ng = []
    Vectors.tsv('money_tax.tsv').each do |r|
      4.times do |m|
        mode = R.of_code(m)
        net = r[0].to_i
        rate = r[1].to_i
        check(ng, r[2 + m], inv { T.tax_of_net(net, rate, mode) }, "tax #{net} #{rate}% #{mode}")
        next if r[2 + m].start_with?('!')

        check(ng, (net + r[2 + m].to_i).to_s, inv { T.gross_of_net(net, rate, mode) }, "gross #{net}")
      end
    end
    assert_no_mismatch(ng)
  end

  def test_tax_in_gross
    ng = []
    Vectors.tsv('money_tax_included.tsv').each do |r|
      4.times do |m|
        mode = R.of_code(m)
        gross = r[0].to_i
        rate = r[1].to_i
        check(ng, r[2 + m], inv { T.tax_in_gross(gross, rate, mode) }, "taxIn #{gross} #{rate}% #{mode}")
        next if r[2 + m].start_with?('!')

        check(ng, (gross - r[2 + m].to_i).to_s, inv { T.net_of_gross(gross, rate, mode) }, "net #{gross}")
      end
    end
    assert_no_mismatch(ng)
  end

  def test_invoice
    ng = []
    Vectors.tsv('money_invoice.tsv').each do |r|
      lines = r[0].split(';').reject(&:empty?).map do |p|
        x = p.split(':')
        T::Line.new(x[0].to_i, x[1].to_i)
      end
      inclusive = r[1] == '1'
      mode = R.of_code(r[2].to_i)
      got = inv do
        T.invoice(lines, inclusive, mode).map { |t| "#{t.rate}:#{t.net}:#{t.tax}:#{t.gross}" }.join(';')
      end
      check(ng, r[3], got, "invoice [#{r[0]}] inclusive=#{r[1]} mode=#{r[2]}")
    end
    assert_no_mismatch(ng)
  end

  def test_kanji_and_commas
    ng = []
    Vectors.tsv('money_kanji.tsv').each do |r|
      n = r[0].to_i
      check(ng, r[1], inv { K.to_kanji(n) }, "kanji #{n}")
      check(ng, r[2], inv { K.to_daiji(n) }, "daiji #{n}")
      check(ng, r[3], inv { K.receipt_amount(n) }, "receipt #{n}")
    end
    Vectors.tsv('money_commas.tsv').each do |r|
      check(ng, r[1], inv { K.with_commas(r[0].to_i) }, "commas #{r[0]}")
    end
    assert_no_mismatch(ng)
  end

  def test_others
    assert_raises(M::MoneyError) { R.of_code(4) }
    assert_raises(M::MoneyError) { T.round(1, 0, R::DOWN) }
    assert_raises(M::MoneyError) { T.round(1, 2, :bogus) }
    assert_equal(-2, T.round(-3, 2, R::HALF_UP))
    assert_equal((2**63 - 1) / 2 + 1, T.round(2**63 - 1, 2, R::HALF_UP))
    assert_equal 3, R.code(R::HALF_EVEN)
  end
end
