# frozen_string_literal: true

# ratio.rate・ratio.series。

require 'set'
require_relative '../bizcore'

require_relative '../bizcore/py'

module HikariKit
  module Ratio
    module RateLib
      Sc = HikariKit::Bizcore::Scaled
      Bz = HikariKit::Bizcore

      UNITS = [100, 1000, 1]
      DIGS = /\A(?:[0-9]+\z)/.freeze
      # (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
      # 途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい（最大で約 10^36）。
      def self.dec_ratio(mn, sn, md, sd, factor, d, mode)
        num = mn * factor
        den = md
        if den < 0
          num, den = -num, -den
        end
        return Sc.div_round(num, den, d + sd - sn, mode)
      end

      def self._col_dec(rows, c)
        ps = []
        for r in Bz::Py.iter(rows)
          if r.length <= c  # nocov: 呼び出し側（Series）が先に列数を検査する
            raise Bz.invalid(nil, '行の列が足りません', error_code: ErrorCodes::ROW_TOO_SHORT)  # nocov: 同上
          end
          ps << Sc.parse_dec(r[c])
        end
        if ps.empty?
          return [[], 0]
        end
        s_u = ps.map { |_, sc| sc }.max
        return [ps.map { |m, sc| Sc.rescale(m, sc, s_u) }, s_u]
      end

      def self._need_flag(v)
        if v < 0 || v > 1
          raise Bz.invalid(nil, '0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return v
      end

      def self._series_key(s)
        if s.length == 4 && Bz::Py.t(DIGS.match(s))
          y = Bz::Py.int(s)
          if y < 1
            raise Bz.range_error('0000 年は扱えません', error_code: ErrorCodes::YEAR_ZERO)
          end
          return [0, y]
        end
        if s.length == 7 && s[4] == '-' && Bz::Py.t(DIGS.match(Bz::Py.slice(s, nil, 4))) && Bz::Py.t(DIGS.match(Bz::Py.slice(s, 5, nil)))
          y, mo = Bz::Py.int(Bz::Py.slice(s, nil, 4)), Bz::Py.int(Bz::Py.slice(s, 5, nil))
          if mo < 1 || mo > 12
            raise Bz.invalid(nil, '月が不正です', error_code: ErrorCodes::BAD_PERIOD_MONTH)
          end
          if y < 1
            raise Bz.range_error('0000 年は扱えません', error_code: ErrorCodes::YEAR_ZERO)
          end
          return [1, y * 12 + mo - 1]
        end
        raise Bz.invalid(nil, '期の書き方が不正です', error_code: ErrorCodes::BAD_PERIOD_TEXT)
      end

      # 割合・伸び率（ratio.rate.*）。
      class Rate
        def self.percent(numer, denom, unit, digits, mode)
          nm, ns = Sc.parse_dec(numer)
          dm, ds = Sc.parse_dec(denom)
          if unit < 0 || unit > 2
            raise Bz.invalid(nil, '単位は 0〜2 です', error_code: ComErrorCodes::BAD_ENUM)
          end
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if dm == 0
            return nil
          end
          return Sc.fmt_dec(RateLib.dec_ratio(nm, ns, dm, ds, UNITS[unit], d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_PERCENT, [numer, denom, unit, digits, mode])
          raise
        end

        def self.share(values, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return []
          end
          total = xs.sum
          if total == 0
            return nil
          end
          return xs.map { |x| Sc.fmt_dec(RateLib.dec_ratio(x, s_u, total, s_u, 100, d, m), d) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_SHARE, [values, digits, mode])
          raise
        end

        def self.share_fit(values, digits)
          xs, _s_u = Sc.parse_dlist(values)
          d = Sc.p_digits(digits)
          if xs.any? { |x| x < 0 }
            raise Bz.invalid(nil, '値が負です', error_code: ErrorCodes::NEGATIVE_VALUE)
          end
          if xs.empty?
            return []
          end
          total = xs.sum
          if total == 0
            return nil
          end
          u = 100 * Sc.pow10(d)
          fl, rem = [], []
          for x in xs
            q, r = (x * u).divmod(total)
            fl << q
            rem << r
          end
          left = u - fl.sum
          order = Bz::Py.sorted((0...xs.length), ->(i) { [-rem[i], i] }, false)
          for i in Bz::Py.slice(order, nil, left)
            fl[i] += 1
          end
          return fl.map { |v| Sc.fmt_dec(v, d) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_SHARE_FIT, [values, digits])
          raise
        end

        def self.growth(current, previous, digits, mode)
          cm, cs = Sc.parse_dec(current)
          pm, ps = Sc.parse_dec(previous)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          s = [cs, ps].max
          c, p_ = Sc.rescale(cm, cs, s), Sc.rescale(pm, ps, s)
          if p_ == 0
            return nil
          end
          return Sc.fmt_dec(RateLib.dec_ratio(c - p_, s, p_.abs, s, 100, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_GROWTH, [current, previous, digits, mode])
          raise
        end

        def self.achievement(actual, target, cap, digits, mode)
          am, as_ = Sc.parse_dec(actual)
          tm, ts = Sc.parse_dec(target)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          capv = nil
          if cap != ''
            cm, cs = Sc.parse_dec(cap)
            if cm < 0
              raise Bz.invalid(nil, '上限が負です', error_code: ErrorCodes::NEGATIVE_VALUE)
            end
            capv = Sc.div_round_nock(cm, 1, d - cs, m)  # 上限は 64 ビットに入らなくてよい（比べるだけ）
          end
          if am < 0 || tm < 0
            raise Bz.invalid(nil, '実績・目標が負です', error_code: ErrorCodes::NEGATIVE_VALUE)
          end
          if tm == 0
            return nil
          end
          v = RateLib.dec_ratio(am, as_, tm, ts, 100, d, m)
          if !capv.nil? && v > capv
            v = capv
          end
          return Sc.fmt_ans(v, d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_ACHIEVEMENT, [actual, target, cap, digits, mode])
          raise
        end

        def self.contribution(current, previous, kind, digits, mode)
          cs_, sc = Sc.parse_dlist(current)
          ps_, sp = Sc.parse_dlist(previous)
          k = RateLib._need_flag(kind)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if cs_.length != ps_.length
            raise Bz.invalid(nil, '件数が違います', error_code: ErrorCodes::COUNT_MISMATCH)
          end
          if cs_.empty?
            return []
          end
          s = [sc, sp].max
          cs2, ps2 = Sc.realign(cs_, sc, s), Sc.realign(ps_, sp, s)
          c_all = cs2.sum
          p_all = ps2.sum
          den = (k == 0) ? p_all : c_all - p_all
          if den == 0
            return nil
          end
          return Bz::Py.zip(cs2, ps2).map { |c, p_| Sc.fmt_dec(RateLib.dec_ratio(c - p_, s, den, s, 100, d, m), d) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_CONTRIBUTION, [current, previous, kind, digits, mode])
          raise
        end

        def self.series_change(table, lag, digits, mode)
          rows = Sc.need_rows(table)
          if lag < 1 || lag > 1200
            raise Bz.invalid(nil, '期数は 1〜1200 です', error_code: ErrorCodes::BAD_LAG)
          end
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          for r in rows
            if r.length < 2
              raise Bz.invalid(nil, '行の列が足りません', error_code: ErrorCodes::ROW_TOO_SHORT)
            end
          end
          keys = rows.map { |r| RateLib._series_key(r[0]) }
          xs, s_u = RateLib._col_dec(rows, 1)
          if rows.empty?
            return []
          end
          if Set.new(keys.map { |k| k[0] }).length > 1
            raise Bz.invalid(nil, '期の書き方がそろっていません', error_code: ErrorCodes::PERIOD_STYLE_MIXED)
          end
          pos = {}
          for tu1_, x in Bz::Py.zip(keys, xs)
            _kind, idx = tu1_
            if pos.key?(idx)
              raise Bz.invalid(nil, '同じ期が 2 回あります', error_code: ErrorCodes::DUPLICATE_PERIOD)
            end
            pos[idx] = x
          end
          out = []
          for r, tu2_, x in Bz::Py.zip(rows, keys, xs)
            _kind, idx = tu2_
            base = pos[idx - lag]
            if base.nil?
              out << [r[0], Sc.fmt_dec(x, s_u), '', '', '']
            elsif base == 0
              out << [r[0], Sc.fmt_dec(x, s_u), Sc.fmt_dec(base, s_u), '', '']
            else
              ratio = RateLib.dec_ratio(x, s_u, base, s_u, 100, d, m)
              growth = RateLib.dec_ratio(x - base, s_u, base.abs, s_u, 100, d, m)
              out << [r[0], Sc.fmt_dec(x, s_u), Sc.fmt_dec(base, s_u), Sc.fmt_dec(ratio, d), Sc.fmt_dec(growth, d)]
            end
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RATE_SERIES_CHANGE, [table, lag, digits, mode])
          raise
        end
      end

      # 時系列（ratio.series.*）。
      class Series
        def self.moving_average(values, window, partial, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          if window < 1 || window > Sc::N_MAX
            raise Bz.invalid(nil, '窓は 1〜100000 です', error_code: ErrorCodes::BAD_WINDOW)
          end
          pt = RateLib._need_flag(partial)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          pre = [0]
          for x in xs
            pre << pre[-1] + x
          end
          out = []
          for i in (0...xs.length)
            lo = [0, i - window + 1].max
            cnt = i - lo + 1
            if cnt < window && pt == 0
              out << ''
            else
              out << Sc.fmt_dec(Sc.div_round(pre[i + 1] - pre[lo], cnt, d - s_u, m), d)
            end
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SERIES_MOVING_AVERAGE, [values, window, partial, digits, mode])
          raise
        end

        def self.cumulative(values)
          xs, s_u = Sc.parse_dlist(values)
          out, t = [], 0
          for x in xs
            t += x
            out << Sc.fmt_ans(t, s_u)
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SERIES_CUMULATIVE, [values])
          raise
        end

        def self.cumulative_share(values, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if xs.empty?
            return []
          end
          total = xs.sum
          if total == 0
            return nil
          end
          out, t = [], 0
          for x in xs
            t += x
            out << Sc.fmt_dec(RateLib.dec_ratio(t, s_u, total, s_u, 100, d, m), d)
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SERIES_CUMULATIVE_SHARE, [values, digits, mode])
          raise
        end

        def self.index(values, base_pos, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          if base_pos < 1
            raise Bz.invalid(nil, '基準の位置は 1 以上です', error_code: ErrorCodes::BAD_BASE_POSITION)
          end
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          if base_pos > xs.length
            raise Bz.invalid(nil, '基準の位置が件数を超えています', error_code: ErrorCodes::BAD_BASE_POSITION)
          end
          base = xs[base_pos - 1]
          if base == 0
            return nil
          end
          return xs.map { |x| Sc.fmt_dec(RateLib.dec_ratio(x, s_u, base, s_u, 100, d, m), d) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SERIES_INDEX, [values, base_pos, digits, mode])
          raise
        end
      end
    end
  end
end
