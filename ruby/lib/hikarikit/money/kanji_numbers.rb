# frozen_string_literal: true

module HikariKit
  module Money
    # 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
    #
    # * 漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）
    # * 大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）
    module KanjiNumbers
      DIGITS = '〇一二三四五六七八九'
      GROUP_UNITS = ['', '万', '億', '兆'].freeze
      MAX = 10_000_000_000_000_000
      DAIJI = { 1 => '壱', 2 => '弐', 3 => '参' }.freeze
      private_constant :DIGITS, :GROUP_UNITS, :DAIJI

      module_function

      # 漢数字。0 は「零」
      def to_kanji(n)
        build(n, false)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_NUMBERS_TO_KANJI, [n])
        raise
      end

      # 大字（壱 弐 参 拾）。0 は「零」
      def to_daiji(n)
        build(n, true)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_NUMBERS_TO_DAIJI, [n])
        raise
      end

      # 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上 1 京未満）
      def receipt_amount(n)
        unless n.is_a?(Integer) && n > 0 && n < MAX
          raise MoneyError.new("金額が範囲外です（1 以上 1 京未満）", error_code: ErrorCodes::RECEIPT_AMOUNT_OUT_OF_RANGE)
        end

        "金#{to_daiji(n)}円也"
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, [n])
        raise
      end

      # 3 桁区切り（-1234567 → -1,234,567）。−(2^63−1)〜2^63−1（−2^63 は範囲外）
      def with_commas(n)
        raise MoneyError, "整数で指定してください: #{n.inspect}" unless n.is_a?(Integer)
        raise MoneyError.new("範囲外です: #{n}", error_code: ComErrorCodes::INT64_MIN) if n < -((1 << 63) - 1)

        s = n.abs.to_s.reverse.scan(/\d{1,3}/).join(',').reverse
        n < 0 ? "-#{s}" : s
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_NUMBERS_WITH_COMMAS, [n])
        raise
      end

      def build(n, daiji)
        unless n.is_a?(Integer) && n >= 0 && n < MAX
          raise MoneyError.new("範囲外です（0 以上 1 京未満）", error_code: ErrorCodes::KANJI_OUT_OF_RANGE)
        end
        return '零' if n == 0

        units = ['千', '百', '十', '']
        vals = [1000, 100, 10, 1]
        out = +''
        3.downto(0) do |gi|
          g = n / (10_000**gi) % 10_000
          next if g == 0

          4.times do |k|
            d = g / vals[k] % 10
            next if d == 0

            out << digit(d, daiji) unless d == 1 && k < 3 && !daiji
            out << (daiji && k == 2 ? '拾' : units[k])
          end
          out << GROUP_UNITS[gi]
        end
        out
      end

      def digit(d, daiji)
        (daiji && DAIJI[d]) || DIGITS[d]
      end
    end
  end
end
