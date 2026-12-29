# frozen_string_literal: true

module HikariKit
  module Fixed
    # 埋め。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める
    module Pad
      module_function

      def fill_width(fill)
        raise B.invalid(nil, '埋め文字は 1 文字です', error_code: ErrorCodes::BAD_FILL_LENGTH) if fill.length != 1

        w = CP.char_width(fill)
        raise B.invalid(nil, '埋め文字が CP932 に無い文字です', error_code: ErrorCodes::FILL_NOT_IN_CP932) if w.nil?

        w
      end

      def pad(s, width, fill, overflow, other, left)
        Width.other_ok(other)
        Width.width_arg(width)
        raise B.invalid(nil, 'あふれたときの扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(overflow)

        fw = fill_width(fill)
        n = Width.byte_length_of(s, other)
        if n > width
          raise B.range_error('幅を超えています', error_code: ErrorCodes::VALUE_TOO_LONG) if overflow.zero?

          s = Width.truncate_of(s, width, other)
          n = Width.byte_length_of(s, other)
        end
        rem = width - n
        pd = fill * (rem / fw)
        pd += ' ' if (rem % fw).positive?
        left ? pd + s : s + pd
      end

      # 左に寄せて右を fill で埋める（幅は CP932 のバイト）
      def ljust(s, width, fill, overflow, other)
        pad(s, width, fill, overflow, other, false)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAD_LJUST, [s, width, fill, overflow, other])
        raise
      end

      # 右に寄せて左を fill で埋める
      def rjust(s, width, fill, overflow, other)
        pad(s, width, fill, overflow, other, true)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAD_RJUST, [s, width, fill, overflow, other])
        raise
      end

      # 数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID
      def zero_pad(n, width, sign)
        Width.width_arg(width)
        raise B.invalid(nil, '符号の扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(sign)
        raise B.invalid(nil, '幅は 1 以上です', error_code: ErrorCodes::BAD_WIDTH) if width < 1

        if n.negative?
          raise B.invalid(nil, '負の数です', error_code: ErrorCodes::NEGATIVE_NOT_ALLOWED) if sign.zero?

          d = (-n).to_s
          raise B.range_error('桁があふれます', error_code: ErrorCodes::DIGITS_OVERFLOW) if d.length + 1 > width

          return "-#{'0' * (width - 1 - d.length)}#{d}"
        end
        d = n.to_s
        raise B.range_error('桁があふれます', error_code: ErrorCodes::DIGITS_OVERFLOW) if d.length > width

        ('0' * (width - d.length)) + d
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAD_ZERO_PAD, [n, width, sign])
        raise
      end
    end
  end
end
