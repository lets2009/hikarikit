# frozen_string_literal: true

module HikariKit
  module DecimalFormat
    # パック 10 進（COMP-3）。1 バイトに 2 桁、最後の半バイトが符号。桁数が偶数なら先頭に 0 の半バイトを足す
    module Packed
      module_function

      # 符号の半バイト → 負なら true・正なら false。有効でなければ nil
      def packed_sign(sign, style, signed)
        return sign == 0xD if style == 2

        unless signed
          return sign == 0xF ? false : nil
        end
        if style.zero?
          return { 0xC => false, 0xD => true, 0xF => false }[sign]
        end

        { 0xA => false, 0xB => true, 0xC => false, 0xD => true, 0xE => false, 0xF => false }[sign]
      end

      # [絶対値の桁の文字列, 負か]。形が読めなければ !PARSE
      def packed_read(h, style, signed)
        raise B.parse_error('空です', error_code: ErrorCodes::EMPTY_DATA) if h.empty?

        nib = h.each_char.map { |c| c.to_i(16) }
        raise B.parse_error('桁に 0〜9 以外があります', error_code: ErrorCodes::BAD_DIGIT_BYTE) if nib[0...-1].any? { |d| d > 9 }

        neg = packed_sign(nib[-1], style, signed)
        raise B.parse_error('符号の半バイトが不正です', error_code: ErrorCodes::BAD_SIGN) if neg.nil?

        [nib[0...-1].map(&:to_s).join, neg]
      end

      # 値をパック 10 進にする。positive_sign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる
      def encode(value, digits, signed, positive_sign, overflow)
        Util.check_enum(positive_sign, 2)
        Util.check_enum(overflow, 2)
        B.check_long_arg(value)
        Util.check_digits(digits)
        a, neg = Util.store_magnitude(value, digits, signed, overflow)
        if !signed
          sign = 0xF
        elsif neg
          sign = 0xD
        else
          sign = positive_sign.zero? ? 0xC : 0xF
        end
        nibbles = a.to_s.rjust(digits, '0')
        nibbles = "0#{nibbles}" if digits.even?
        [nibbles + '0123456789abcdef'[sign]].pack('H*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PACKED_ENCODE, [value, digits, signed, positive_sign, overflow])
        raise
      end

      # パック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。読めなければ !PARSE
      def decode(data, style, signed)
        Util.check_enum(style, 3)
        h = Util.hex_of(data)
        digits, neg = packed_read(h, style, signed)
        raise B.range_error('バイト数が多すぎます', error_code: ErrorCodes::TOO_MANY_BYTES) if h.length / 2 > MAX_PACKED_BYTES

        v = digits.to_i # 1 バイト以上なので桁は 1 つ以上ある
        raise B.range_error('18 桁を超えます', error_code: ErrorCodes::VALUE_TOO_MANY_DIGITS) if v >= 10**18

        neg ? -v : v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PACKED_DECODE, [data, style, signed])
        raise
      end

      # パック 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID
      def is_valid(data, style, signed)
        Util.check_enum(style, 3)
        begin
          packed_read(Util.hex_of(data), style, signed)
        rescue B::Error => e
          raise unless e.kind == :parse  # nocov: 読み取りが出す例外は :parse だけ

          return false
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PACKED_IS_VALID, [data, style, signed])
        raise
      end
    end
  end
end
