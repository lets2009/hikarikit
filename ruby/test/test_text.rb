# frozen_string_literal: true

require_relative 'test_helper'

class TestText < Minitest::Test
  include VectorAssertions

  T = HikariKit::Text

  # 成功なら結果、TextError なら "!INVALID@位置"
  def run_t
    yield
  rescue T::TextError => e
    "!INVALID@#{e.index}"
  end

  def hex(bytes)
    bytes.unpack1('H*').upcase
  end

  def test_hankaku
    ng = []
    Vectors.tsv('text_hankaku.tsv').each do |r|
      check(ng, r[2], T::Kana.to_hankaku(r[0], r[1].to_i), "hankaku [#{r[0]}] flags=#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_zenkaku
    ng = []
    Vectors.tsv('text_zenkaku.tsv').each do |r|
      check(ng, r[2], T::Kana.to_zenkaku(r[0], r[1].to_i), "zenkaku [#{r[0]}] flags=#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_hira_kata
    ng = []
    Vectors.tsv('text_kana.tsv').each do |r|
      check(ng, r[1], T::Kana.hiragana_to_katakana(r[0]), "hira→kata [#{r[0]}]")
      check(ng, r[2], T::Kana.katakana_to_hiragana(r[0]), "kata→hira [#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_zengin
    ng = []
    Vectors.tsv('text_zengin.tsv').each do |r|
      ext = r[1] == '1'
      check(ng, r[2], run_t { T::Zengin.to_zengin(r[0], ext) }, "zengin [#{r[0]}] ext=#{r[1]}")
      check(ng, r[3], run_t { hex(T::Zengin.to_zengin_bytes(r[0], ext)) }, "zenginBytes [#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  def test_account_name
    ng = []
    Vectors.tsv('text_zengin_name.tsv').each do |r|
      ext = r[1] == '1'
      check(ng, r[2], run_t { T::Zengin.account_name(r[0], ext) }, "accountName [#{r[0]}] ext=#{r[1]}")
    end
    assert_no_mismatch(ng)
  end

  def test_cp932
    ng = []
    Vectors.tsv('text_cp932.tsv').each do |r|
      check(ng, r[1], T::Cp932.find_non_cp932(r[0]), "find [#{r[0]}]")
      check(ng, r[2], T::Cp932.to_cp932_safe(r[0]), "safe [#{r[0]}]")
      check(ng, r[3], T::Cp932.find_non_cp932(T::Cp932.to_cp932_safe(r[0])), "safe→find [#{r[0]}]")
      check(ng, (r[1] == '-1').to_s, T::Cp932.cp932?(r[0]).to_s, "is [#{r[0]}]")
    end
    assert_no_mismatch(ng)
  end

  # Ruby 自身の CP932 変換（Windows-31J）と、表が全部一致するか
  def test_cp932_table_matches_ruby_encoding
    ng = []
    (0..0xFFFF).each do |c|
      if c >= 0xD800 && c <= 0xDFFF
        refute T::Cp932.cp932_char?(c)
        next
      end
      s = [c].pack('U')
      round_trip = begin
        s.encode(Encoding::Windows_31J).encode(Encoding::UTF_8) == s
      rescue EncodingError
        false
      end
      ng << format('U+%04X 表=%s Ruby=%s', c, T::Cp932.cp932_char?(c), round_trip) if round_trip != T::Cp932.cp932_char?(c)
    end
    assert_empty ng, "#{ng.size} 件\n#{ng.first(30).join("\n")}"
  end

  def test_misc
    # タブは TSV に書けないのでここで
    assert_equal 5, assert_raises(T::TextError) { T::Zengin.to_zengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false) }.index
    # 4 バイト文字を壊さない・位置はコードポイントで数える
    assert_equal '𠮷ABC', T::Kana.to_hankaku('𠮷ＡＢＣ', T::Kana::ALL)
    assert_equal 2, assert_raises(T::TextError) { T::Zengin.to_zengin('ヤマ𠮷', false) }.index
    assert_equal 2, T::Cp932.find_non_cp932('あい𠮷う')
    # 略語表
    assert_equal 'ｶ', T::Zengin.find_abbreviation('株式会社').kana
    assert_equal :business, T::Zengin.find_abbreviation('生命保険').category
    assert_nil T::Zengin.find_abbreviation('株式')
    assert_equal 64, T::Zengin.abbreviations.size
    refute_nil T::Kana.to_zenkaku('', T::Kana::ALL)
  end
end
