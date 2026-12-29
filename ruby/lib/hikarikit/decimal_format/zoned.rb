# frozen_string_literal: true

module HikariKit
  module DecimalFormat
    # ゾーン 10 進（1 バイトに 1 桁。符号は最後の桁）
    module Zoned
      POS_LETTERS = '{ABCDEFGHI'
      NEG_LETTERS = '}JKLMNOPQR'
      ALLOWED0 = { 0xC => false, 0xD => true, 0xF => false }.freeze
      ALLOWED1 = { 0xA => false, 0xB => true, 0xC => false, 0xD => true, 0xE => false, 0xF => false }.freeze

      module_function

      def zoned_read(h, style, signed)
        raise B.parse_error('空です', error_code: ErrorCodes::EMPTY_DATA) if h.empty?

        bs = (0...h.length).step(2).map { |i| h[i, 2].to_i(16) }
        digs = []
        neg = false
        bs.each_with_index do |b, i|
          last = i == bs.length - 1
          d = nil
          if [0, 1].include?(style)
            z = b >> 4
            d = b & 15
            raise B.parse_error('桁に 0〜9 以外があります', error_code: ErrorCodes::BAD_DIGIT_BYTE) if d > 9

            if !last || !signed
              raise B.parse_error('ゾーンが F ではありません', error_code: ErrorCodes::BAD_DIGIT_BYTE) if z != 0xF
            else
              allowed = style.zero? ? ALLOWED0 : ALLOWED1
              raise B.parse_error('符号のゾーンが不正です', error_code: ErrorCodes::BAD_SIGN) unless allowed.key?(z)

              neg = allowed[z]
            end
          elsif style == 2
            if b >= 0x30 && b <= 0x39
              d = b - 0x30
            elsif last && signed && b >= 0x70 && b <= 0x79
              d = b - 0x70
              neg = true
            else
              raise B.parse_error('桁が不正です', error_code: ErrorCodes::BAD_DIGIT_BYTE)
            end
          elsif last && signed
            ch = b < 128 ? b.chr : ''
            if !ch.empty? && POS_LETTERS.include?(ch)
              d = POS_LETTERS.index(ch)
            elsif !ch.empty? && NEG_LETTERS.include?(ch)
              d = NEG_LETTERS.index(ch)
              neg = true
            else
              raise B.parse_error('符号の文字が不正です', error_code: ErrorCodes::BAD_SIGN)
            end
          elsif b >= 0x30 && b <= 0x39
            d = b - 0x30
          else
            raise B.parse_error('桁が不正です', error_code: ErrorCodes::BAD_DIGIT_BYTE)
          end
          digs << d
        end
        [digs.map(&:to_s).join, neg]
      end

      # 値をゾーン 10 進にする。style: 0 EBCDIC・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・3 ASCII の文字の符号（正 { A〜I・負 } J〜R）
      def encode(value, digits, signed, style, positive_sign, overflow)
        Util.check_enum(style, 4)
        Util.check_enum(positive_sign, 2)
        Util.check_enum(overflow, 2)
        B.check_long_arg(value)
        Util.check_digits(digits)
        a, neg = Util.store_magnitude(value, digits, signed, overflow)
        ds = a.to_s.rjust(digits, '0').each_char.map(&:to_i)
        out = []
        ebcdic = [0, 1].include?(style)
        ds.each_with_index do |d, i|
          last = i == digits - 1
          if ebcdic
            zone = 0xF
            zone = (neg ? 0xD : (positive_sign.zero? ? 0xC : 0xF)) if last && signed
            out << (zone * 16 + d)
          elsif style == 2
            out << ((last && signed && neg ? 0x70 : 0x30) + d)
          elsif last && signed
            out << (neg ? NEG_LETTERS : POS_LETTERS)[d].ord
          else
            out << (0x30 + d)
          end
        end
        out.pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZONED_ENCODE, [value, digits, signed, style, positive_sign, overflow])
        raise
      end

      # ゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE
      def decode(data, style, signed)
        Util.check_enum(style, 4)
        h = Util.hex_of(data)
        digits, neg = zoned_read(h, style, signed)
        raise B.range_error('バイト数が多すぎます', error_code: ErrorCodes::TOO_MANY_BYTES) if h.length / 2 > MAX_ZONED_BYTES

        v = digits.to_i
        raise B.range_error('18 桁を超えます', error_code: ErrorCodes::VALUE_TOO_MANY_DIGITS) if v >= 10**18

        neg ? -v : v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZONED_DECODE, [data, style, signed])
        raise
      end

      # ゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID
      def is_valid(data, style, signed)
        Util.check_enum(style, 4)
        begin
          zoned_read(Util.hex_of(data), style, signed)
        rescue B::Error => e
          raise unless e.kind == :parse  # nocov: 読み取りが出す例外は :parse だけ

          return false
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZONED_IS_VALID, [data, style, signed])
        raise
      end
    end
  end
end
