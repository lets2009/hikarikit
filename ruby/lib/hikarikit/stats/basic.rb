# frozen_string_literal: true

# stats.basic: 基本の統計。値の一覧は小数の文字列のリスト（空のリストは 0 件）。

require_relative '../bizcore'

require_relative '../bizcore/py'

module HikariKit
  module Stats
    module BasicLib
      Sc = HikariKit::Bizcore::Scaled
      Bz = HikariKit::Bizcore

      def self._mode_counts(xs)
        cnt = {}
        for x in Bz::Py.iter(xs)
          cnt[x] = cnt.fetch(x, 0) + 1
        end
        return cnt
      end

      # 昇順の ys（整数）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)。
      # 途中の積（値 × 分母）は 64 ビットを超えてよい。
      def self._quantile_rat(ys, a, b, method_)
        n = ys.length
        x_u = lambda do |k|
          if k < 1
            return ys[0]
          end
          if k > n
            return ys[n - 1]
          end
          return ys[k - 1]
        end
        if method_ == 1
          j = (n * a + b - 1) / b
          return [x_u.call(j), 1]
        end
        if method_ == 2
          na = n * a
          if na % b == 0
            j = na / b
            return [x_u.call(j) + x_u.call(j + 1), 2]
          end
          return [x_u.call((na + b - 1) / b), 1]
        end
        if method_ == 3
          h_u = 2 * n * a - b
          d2_u = 2 * b
          j, r = h_u / d2_u, h_u % d2_u
          gamma0 = (r == 0 && j % 2 == 0)
          return [gamma0 ? x_u.call(j) : x_u.call(j + 1), 1]
        end
        na = n * a
        if method_ == 4
          h_u, dn_u = na, b
        elsif method_ == 5
          h_u, dn_u = 2 * na + b, 2 * b
        elsif method_ == 6
          h_u, dn_u = (n + 1) * a, b
        elsif method_ == 7
          h_u, dn_u = (n - 1) * a + b, b
        elsif method_ == 8
          h_u, dn_u = (3 * n + 1) * a + b, 3 * b
        else
          h_u, dn_u = (8 * n + 2) * a + 3 * b, 8 * b
        end
        j, r = h_u / dn_u, h_u % dn_u
        return [x_u.call(j) * (dn_u - r) + x_u.call(j + 1) * r, dn_u]
      end

      # 分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)。
      def self._parse_p(p_)
        m, s = Sc.parse_dec(p_)
        if s > 4 || m < 0 || m > 10 ** s
          raise Bz.invalid(nil, '位置は 0〜1（小数点以下 4 桁まで）です', error_code: ErrorCodes::BAD_QUANTILE_POSITION)
        end
        return [m, 10 ** s]
      end

      def self._need_method(method_)
        if method_ < 1 || method_ > 9
          raise Bz.invalid(nil, '方法は 1〜9 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return method_
      end

      def self._need_flag(v)
        if v < 0 || v > 1
          raise Bz.invalid(nil, '0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return v
      end

      # n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
      # 最大で n=10^5・|x−x0|<2×10^15 のとき約 4×10^40（136 ビット）。
      def self._ss(xs)
        n = xs.length
        t = 0
        q = 0
        for x in Bz::Py.iter(xs)
          r = x - xs[0]
          t += r
          q += r * r
        end
        return [n * q - t * t, t]
      end

      def self._var_den(n, kind)
        return (kind == 0) ? n * n : n * (n - 1)
      end

      # 基本の統計（stats.basic.*）。
      class Stats
        def self.count(values)
          xs, _ = Sc.parse_dlist(values)
          return xs.length
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_COUNT, [values])
          raise
        end

        def self.sum(values)
          xs, s_u = Sc.parse_dlist(values)
          return Sc.fmt_ans(xs.sum, s_u)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_SUM, [values])
          raise
        end

        def self.min(values)
          xs, s_u = Sc.parse_dlist(values)
          return !xs.empty? ? Sc.fmt_dec(xs.min, s_u) : nil
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MIN, [values])
          raise
        end

        def self.max(values)
          xs, s_u = Sc.parse_dlist(values)
          return !xs.empty? ? Sc.fmt_dec(xs.max, s_u) : nil
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MAX, [values])
          raise
        end

        def self.range(values)
          xs, s_u = Sc.parse_dlist(values)
          return !xs.empty? ? Sc.fmt_dec(xs.max - xs.min, s_u) : nil
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_RANGE, [values])
          raise
        end

        def self.mean(values, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return nil
          end
          return Sc.fmt_dec(Sc.scaled_div(xs.sum, xs.length, s_u, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MEAN, [values, digits, mode])
          raise
        end

        def self.median(values, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return nil
          end
          ys = xs.sort
          n = ys.length
          if n % 2 == 1
            return Sc.fmt_dec(Sc.scaled_div(ys[n / 2], 1, s_u, d, m), d)
          end
          return Sc.fmt_dec(Sc.scaled_div(ys[n / 2 - 1] + ys[n / 2], 2, s_u, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MEDIAN, [values, digits, mode])
          raise
        end

        def self.mode(values, tie)
          xs, s_u = Sc.parse_dlist(values)
          t = BasicLib._need_flag(tie)
          if xs.empty?
            return nil
          end
          cnt = BasicLib._mode_counts(xs)
          mx = cnt.values.max
          if mx == 1
            return nil
          end
          cands = cnt.to_a.select { |k, c| c == mx }.map { |k, c| k }.sort
          return Sc.fmt_dec((t == 0) ? cands[0] : cands[-1], s_u)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MODE, [values, tie])
          raise
        end

        def self.modes(values)
          xs, s_u = Sc.parse_dlist(values)
          if xs.empty?
            return nil
          end
          cnt = BasicLib._mode_counts(xs)
          mx = cnt.values.max
          if mx == 1
            return nil
          end
          return cnt.to_a.select { |k, c| c == mx }.map { |k, c| k }.sort.map { |k| Sc.fmt_dec(k, s_u) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_MODES, [values])
          raise
        end

        def self.quantile(values, p_, method_, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          num, den = BasicLib._parse_p(p_)
          meth = BasicLib._need_method(method_)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return nil
          end
          n_, dn = BasicLib._quantile_rat(xs.sort, num, den, meth)
          return Sc.fmt_dec(Sc.scaled_div(n_, dn, s_u, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_QUANTILE, [values, p_, method_, digits, mode])
          raise
        end

        def self.iqr(values, method_, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          meth = BasicLib._need_method(method_)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return nil
          end
          ys = xs.sort
          n1, d1 = BasicLib._quantile_rat(ys, 1, 4, meth)
          n3, d3 = BasicLib._quantile_rat(ys, 3, 4, meth)
          return Sc.fmt_dec(Sc.scaled_div(n3 * d1 - n1 * d3, d1 * d3, s_u, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_IQR, [values, method_, digits, mode])
          raise
        end

        def self.variance(values, kind, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          k = BasicLib._need_flag(kind)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          n = xs.length
          if n == 0 || (k == 1 && n < 2)
            return nil
          end
          w, _ = BasicLib._ss(xs)
          return Sc.fmt_dec(Sc.scaled_div(w, BasicLib._var_den(n, k), 2 * s_u, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_VARIANCE, [values, kind, digits, mode])
          raise
        end

        def self.stddev(values, kind, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          k = BasicLib._need_flag(kind)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          n = xs.length
          if n == 0 || (k == 1 && n < 2)
            return nil
          end
          w, _ = BasicLib._ss(xs)
          return Sc.fmt_dec(Sc.sqrt_ratio_round(w, BasicLib._var_den(n, k) * Sc.pow10(2 * s_u), d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_STDDEV, [values, kind, digits, mode])
          raise
        end

        def self.covariance(xs_, ys_, kind, digits, mode)
          xs, sx = Sc.parse_dlist(xs_)
          ys, sy = Sc.parse_dlist(ys_)
          k = BasicLib._need_flag(kind)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.length != ys.length
            raise Bz.invalid(nil, '件数が違います', error_code: ErrorCodes::COUNT_MISMATCH)
          end
          n = xs.length
          if n == 0 || (k == 1 && n < 2)
            return nil
          end
          tx = ty = q = 0
          for x, y in Bz::Py.zip(xs, ys)
            rx, ry = x - xs[0], y - ys[0]
            tx += rx
            ty += ry
            q += rx * ry
          end
          return Sc.fmt_dec(Sc.scaled_div(n * q - tx * ty, BasicLib._var_den(n, k), sx + sy, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_COVARIANCE, [xs_, ys_, kind, digits, mode])
          raise
        end

        def self.weighted_mean(values, weights, digits, mode)
          xs, sx = Sc.parse_dlist(values)
          ws, _ = Sc.parse_dlist(weights)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.length != ws.length
            raise Bz.invalid(nil, '件数が違います', error_code: ErrorCodes::COUNT_MISMATCH)
          end
          if ws.any? { |w| w < 0 }
            raise Bz.invalid(nil, '重みが負です', error_code: ErrorCodes::NEGATIVE_WEIGHT)
          end
          if xs.empty?
            return nil
          end
          num = Bz::Py.zip(xs, ws).map { |x, w| x * w }.sum
          tw = ws.sum
          if tw == 0
            return nil
          end
          return Sc.fmt_dec(Sc.scaled_div(num, tw, sx, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_WEIGHTED_MEAN, [values, weights, digits, mode])
          raise
        end

        def self.sqrt(value, digits, mode)
          mm, s = Sc.parse_dec(value)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if mm < 0
            raise Bz.invalid(nil, '負の値の平方根です', error_code: Bz::ErrorCodes::NEGATIVE_SQRT)
          end
          return Sc.fmt_dec(Sc.sqrt_ratio_round(mm, Sc.pow10(s), d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_SQRT, [value, digits, mode])
          raise
        end

        def self.round(value, digits, mode)
          mm, s = Sc.parse_dec(value)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if d >= s
            return Sc.fmt_dec(Sc.ck(mm * Sc.pow10(d - s)), d)
          end
          return Sc.fmt_dec(Bz.round_div(mm, Sc.pow10(s - d), m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BASIC_ROUND, [value, digits, mode])
          raise
        end
      end
    end
  end
end
