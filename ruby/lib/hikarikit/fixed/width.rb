# frozen_string_literal: true

module HikariKit
  module Fixed
    B = HikariKit::Bizcore
    CP = HikariKit::CharEncoding::Cp932
    MAX_WIDTH = 100_000
    MAX_FIELDS = 1000

    # 文字列の幅（CP932 のバイト数）。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える
    module Width
      module_function

      def w(c, other, pos)
        w = CP.char_width(c)
        if w.nil?
          raise B.invalid(pos.to_s, error_code: ErrorCodes::CHAR_NOT_IN_CP932) if other.zero?

          return other
        end
        w
      end

      def other_ok(other)
        raise B.invalid(nil, 'CP932 に無い文字の扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(other)
      end

      def width_arg(width)
        raise B.invalid(nil, '幅が負です', error_code: ErrorCodes::BAD_WIDTH) if width.negative?
        raise B.range_error('幅が大きすぎます', error_code: ErrorCodes::WIDTH_TOO_LARGE) if width > MAX_WIDTH
      end

      def byte_length_of(s, other)
        t = 0
        s.each_char.with_index { |c, i| t += w(c, other, i) }
        t
      end

      def truncate_of(s, width, other)
        tot = 0
        chars = s.chars
        chars.each_with_index do |c, i|
          wd = w(c, other, i)
          return chars[0, i].join if tot + wd > width

          tot += wd
        end
        s
      end

      # CP932 に直したときのバイト数
      def byte_length(s, other)
        other_ok(other)
        byte_length_of(s, other)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WIDTH_BYTE_LENGTH, [s, other])
        raise
      end

      # width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE
      def fits(s, width, other)
        other_ok(other)
        width_arg(width)
        byte_length_of(s, other) <= width
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WIDTH_FITS, [s, width, other])
        raise
      end

      # width バイトに収まる先頭の部分（全角を半分に切らない）
      def truncate(s, width, other)
        other_ok(other)
        width_arg(width)
        truncate_of(s, width, other)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WIDTH_TRUNCATE, [s, width, other])
        raise
      end
    end
  end
end
