# frozen_string_literal: true

module HikariKit
  module Bizcore
    INT64_MAX = (1 << 63) - 1
    INT64_MIN = -(1 << 63)
    INT32_MAX = (1 << 31) - 1
    INT32_MIN = -(1 << 31)

    # 端数処理の番号（どのモジュールも同じ）
    ROUND_DOWN = 0
    HALF_UP = 1
    ROUND_UP = 2
    HALF_EVEN = 3
    HALF_DOWN = 4

    module_function

    # 空でなく、ASCII の 0〜9 だけか
    def ascii_digits?(s)
      s.is_a?(String) && !s.empty? && s.match?(/\A[0-9]+\z/)
    end

    # |x| が 2^63−1 を超えたら !RANGE。x を返す
    def check_i64(x, error = nil)
      raise(error || range_error('64 ビットの整数に入りません', error_code: ErrorCodes::INT64_OVERFLOW)) if x > INT64_MAX || x < -INT64_MAX

      x
    end

    # long の引数の −2^63 はどの関数でも受けない（!INVALID）
    def check_long_arg(x)
      raise invalid(nil, '64 ビットの最小値は受けません', error_code: ComErrorCodes::INT64_MIN) if x == INT64_MIN

      x
    end

    # 端数処理の番号が 0〜3（allow_half_down なら 0〜4）でなければ !INVALID
    def check_round_mode(mode, allow_half_down = false)
      raise invalid(nil, '端数処理の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless mode.is_a?(Integer) && mode >= 0 && mode <= (allow_half_down ? 4 : 3)

      mode
    end

    # n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）
    def round_div(n, d, mode)
      raise invalid(nil, '割る数が 0 以下です', error_code: ErrorCodes::BAD_DIVISOR) if d <= 0

      a = n.negative? ? -n : n
      q, r = a.divmod(d)
      if r.zero? || mode == ROUND_DOWN
        up = false
      elsif mode == ROUND_UP
        up = true
      else
        twice = 2 * r
        if twice != d
          up = twice > d
        elsif mode == HALF_UP
          up = true
        elsif mode == HALF_EVEN
          up = q.odd?
        elsif mode == HALF_DOWN
          up = false
        else
          raise invalid(nil, '端数処理の番号が不正です', error_code: ComErrorCodes::BAD_ENUM)
        end
      end
      raise invalid(nil, '端数処理の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [ROUND_DOWN, HALF_UP, ROUND_UP, HALF_EVEN, HALF_DOWN].include?(mode)

      v = up ? q + 1 : q
      n.negative? ? -v : v
    end

    # a × b ÷ c（c > 0）を端数処理した整数。答えの絶対値が limit を超えたら !RANGE
    def muldiv(a, b, c, mode, limit = INT64_MAX)
      v = round_div(a * b, c, mode)
      raise range_error('答えが範囲に入りません', error_code: ErrorCodes::ANSWER_OUT_OF_RANGE) if v > limit || v < -limit

      v
    end

    # n（0 以上）の平方根の整数部
    def isqrt(n)
      raise invalid(nil, '負の数の平方根です', error_code: ErrorCodes::NEGATIVE_SQRT) if n.negative?

      Integer.sqrt(n)
    end

    # 文字列の中の整数。形は -?[0-9]+（ASCII だけ）で 18 桁まで。形の誤り・18 桁超・lo 未満は !INVALID@where。
    # hi を超えると !INVALID@where（range_is_error なら !RANGE）
    def parse_ascii_int(s, lo = nil, hi = nil, where = nil, range_is_error = false)
      raise invalid(where, '整数ではありません', error_code: ErrorCodes::NOT_INTEGER) if !s.is_a?(String) || !s.match?(/\A-?[0-9]+\z/) || s.delete_prefix('-').length > 18

      v = s.to_i
      raise invalid(where, '範囲の外です', error_code: ErrorCodes::INTEGER_NOT_ALLOWED) if lo && v < lo
      if hi && v > hi
        raise range_error('範囲の外です', error_code: ErrorCodes::INTEGER_TOO_LARGE) if range_is_error

        raise invalid(where, '範囲の外です', error_code: ErrorCodes::INTEGER_NOT_ALLOWED)
      end
      v
    end
  end
end
