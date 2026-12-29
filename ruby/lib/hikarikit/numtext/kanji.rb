# frozen_string_literal: true

module HikariKit
  module Numtext
    # 漢数字・大字
    module Kanji
      KD = { '〇' => 0, '一' => 1, '二' => 2, '三' => 3, '四' => 4, '五' => 5, '六' => 6, '七' => 7, '八' => 8, '九' => 9,
             '壱' => 1, '弐' => 2, '参' => 3 }.freeze
      KS = { '十' => 1, '拾' => 1, '百' => 2, '千' => 3 }.freeze
      KB = { '万' => 1, '億' => 2, '兆' => 3 }.freeze
      KANJI_MAX = 60
      KANJI_VALUE_LIMIT = 10**16

      module_function

      # 漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。読めなければ !PARSE（60 文字まで）
      def parse(text)
        raise B.parse_error('文字列が長すぎます', error_code: ErrorCodes::TEXT_TOO_LONG) if text.length > KANJI_MAX

        t = text
        t = t[1..] if t.start_with?('金')
        if t.end_with?('円也')
          t = t[0...-2]
        elsif t.end_with?('円')
          t = t[0...-1]
        end
        raise B.parse_error('数字がありません', error_code: ErrorCodes::NOT_A_NUMBER) if t.empty?
        return 0 if t == '零'

        chars = t.chars
        if chars.all? { |c| KD.key?(c) }
          raise B.range_error('桁数が多すぎます', error_code: ErrorCodes::TOO_MANY_DIGITS) if chars.length > 16

          v = 0
          chars.each { |c| v = v * 10 + KD[c] }
          return v
        end
        pos = 0
        n = chars.length
        last_big = 4
        total = 0
        loop do
          sec = 0
          last_small = 4
          any_term = false
          loop do
            d = nil
            if pos < n && KD.key?(chars[pos]) && chars[pos] != '〇'
              d = KD[chars[pos]]
              pos += 1
            end
            if pos < n && KS.key?(chars[pos])
              o = KS[chars[pos]]
              raise B.parse_error('単位の順序が不正です', error_code: ErrorCodes::BAD_UNIT_ORDER) if o >= last_small

              sec += (d.nil? ? 1 : d) * (10**o)
              last_small = o
              pos += 1
              any_term = true
              next
            end
            unless d.nil?
              sec += d
              any_term = true
            end
            break
          end
          raise B.parse_error('数字がありません', error_code: ErrorCodes::NOT_A_NUMBER) unless any_term

          if pos < n && KB.key?(chars[pos])
            o = KB[chars[pos]]
            raise B.parse_error('単位の順序が不正です', error_code: ErrorCodes::BAD_UNIT_ORDER) if o >= last_big

            total += sec * (10**(4 * o))
            last_big = o
            pos += 1
            break if pos == n

            next
          end
          total += sec
          raise B.parse_error('読めない文字があります', error_code: ErrorCodes::NOT_A_NUMBER) if pos != n

          break
        end
        total
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_PARSE, [text])
        raise
      end

      # 数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE
      def to_positional(number)
        B.check_long_arg(number)
        raise B.range_error('範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if number.negative? || number >= KANJI_VALUE_LIMIT

        number.to_s.each_char.map { |c| '〇一二三四五六七八九'[c.to_i] }.join
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KANJI_TO_POSITIONAL, [number])
        raise
      end
    end
  end
end
