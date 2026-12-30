# frozen_string_literal: true

module HikariKit
  module Migrate
    # 項目の値 1 つの変換（関数 id migrate.value.*）。仕様は 説明書_データ移行モジュール.md
    module MigrateValue
      B = HikariKit::Bizcore
      K = Core

      module_function

      def need_mode4(m)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2, 3].include?(m)
      end

      # 空のゆれ（空・NULL・-・n/a など）かどうか調べる
      def is_blank(t)
        K.blank?(t)
      end

      # 真偽のゆれ（1・Y・有・○ など）を真偽にする
      def parse_bool(t)
        K.parse_bool(t)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_PARSE_BOOL, [t])
        raise
      end

      # 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする
      def parse_number(t, mode)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)

        v, s = K.read_number(t, mode)
        K.fmt_dec(v, s)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_PARSE_NUMBER, [t, mode])
        raise
      end

      # 小数点以下の桁数をそろえる（端数処理を選ぶ）
      def set_scale(t, scale, mode)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if scale.negative? || scale > 18

        need_mode4(mode)
        v, s = K.read_number(t, 0)
        r = K.rescale(v, s, scale, mode)
        raise B.range_error(error_code: ErrorCodes::NUMBER_TOO_LONG) if K.ndigits(r) > K::MAX_DIGITS

        K.fmt_dec(r, scale)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_SET_SCALE, [t, scale, mode])
        raise
      end

      # DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）
      def fit_decimal(t, prec, scale, mode)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if prec < 1 || prec > K::MAX_DIGITS || scale.negative? || scale > prec

        need_mode4(mode)
        v, s = K.read_number(t, 0)
        r = K.rescale(v, s, scale, mode)
        ip = r.abs / (10**scale)
        raise B.range_error(error_code: ErrorCodes::DECIMAL_OVERFLOW) if (ip.zero? ? 0 : ip.to_s.length) > prec - scale

        K.fmt_dec(r, scale)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_FIT_DECIMAL, [t, prec, scale, mode])
        raise
      end

      # 整数の型（8・16・32・64 ビット）に収まるか確かめる
      def fit_int(t, bits, signed)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [8, 16, 32, 64].include?(bits)

        v, = K.read_number(t, 1)
        lo, hi = signed ? [-(1 << (bits - 1)), (1 << (bits - 1)) - 1] : [0, (1 << bits) - 1]
        raise B.range_error(error_code: ErrorCodes::INT_OVERFLOW) if v < lo || v > hi

        v.to_s
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_FIT_INT, [t, bits, signed])
        raise
      end

      # 文字列の長さを数える（文字数・CP932 のバイト数・UTF-8 のバイト数）
      def length(t, unit)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(unit)

        K.surrogate_free(t)
        K.text_length(t, unit)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_LENGTH, [t, unit])
        raise
      end

      # 文字列を上限の長さに切る／誤りにする
      def fit_text(t, mx, unit, mode)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if mx < 1
        raise B.range_error(error_code: ErrorCodes::VALUE_TOO_LARGE) if mx > K::MAX_LEN
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) if ![0, 1, 2].include?(unit) || ![0, 1].include?(mode)

        K.surrogate_free(t)
        chars = t.chars
        lens = chars.map { |c| K.char_len(c, unit) }
        total = 0
        k = 0
        while k < chars.length && total + lens[k] <= mx
          total += lens[k]
          k += 1
        end
        raise B.range_error(error_code: ErrorCodes::TEXT_TOO_LONG) if k < chars.length && mode == 1

        chars[0, k].join
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_FIT_TEXT, [t, mx, unit, mode])
        raise
      end

      # 決まった幅まで詰める（ゼロ埋めなど）
      def pad(t, w, fill, side)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if w.negative?
        raise B.range_error(error_code: ErrorCodes::VALUE_TOO_LARGE) if w > K::MAX_LEN
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if fill.length != 1 || ![0, 1].include?(side)

        n = t.length
        return t if n >= w

        side.zero? ? (fill * (w - n)) + t : t + (fill * (w - n))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_PAD, [t, w, fill, side])
        raise
      end

      # 文字列を切り出す（1 始まり・文字単位）
      def substr(t, start, ln)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if start < 1 || ln.negative?
        raise B.range_error(error_code: ErrorCodes::VALUE_TOO_LARGE) if start > K::MAX_LEN || ln > K::MAX_LEN

        t[start - 1, ln] || ''
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_SUBSTR, [t, start, ln])
        raise
      end

      # 区切り文字で分けて n 番目を取る
      def split_part(t, delim, idx)
        raise B.invalid(error_code: ErrorCodes::BAD_ARGUMENT) if delim.empty? || idx < 1
        raise B.range_error(error_code: ErrorCodes::VALUE_TOO_LARGE) if idx > K::MAX_LEN

        parts = split_str(t, delim)
        idx <= parts.length ? parts[idx - 1] : ''
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_SPLIT_PART, [t, delim, idx])
        raise
      end

      # Python の str.split(delim)（delim は空でない・末尾の空の部分も残す・空の文字列は ['']）
      def split_str(t, delim)
        out = []
        start = 0
        while (i = t.index(delim, start))
          out << t[start...i]
          start = i + delim.length
        end
        out << t[start..]
        out
      end
    end
  end
end
