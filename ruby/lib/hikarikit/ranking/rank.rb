# frozen_string_literal: true

# ranking.rank・ranking.abc。

require_relative '../bizcore'

require_relative '../bizcore/py'

module HikariKit
  module Ranking
    module RankLib
      Bz = HikariKit::Bizcore
      Sc = HikariKit::Bizcore::Scaled

      # 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。
      def self._col_dec(rows, c)
        ps = []
        for r in Bz::Py.iter(rows)
          if r.length <= c
            raise Bz.invalid(nil, '行の列が足りません', error_code: ErrorCodes::ROW_TOO_SHORT)
          end
          ps << Sc.parse_dec(r[c])
        end
        if ps.empty?
          return [[], 0]
        end
        s_u = ps.map { |_, sc| sc }.max
        return [ps.map { |m, sc| Sc.rescale(m, sc, s_u) }, s_u]
      end

      def self._need01(v)
        if v < 0 || v > 1
          raise Bz.invalid(nil, '0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return v
      end

      def self._need_ties(v)
        if v < 0 || v > 3
          raise Bz.invalid(nil, '同順位の付け方は 0〜3 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return v
      end

      # 順位づけの並び（順位 1 が先頭）。同じ値は入力の順。
      def self._order_idx(xs, order)
        if order == 0
          return Bz::Py.sorted((0...xs.length), ->(i) { [-xs[i], i] }, false)
        end
        return Bz::Py.sorted((0...xs.length), ->(i) { [xs[i], i] }, false)
      end

      # 各要素の順位（文字列）を入力の順に返す。
      def self._ranks(xs, order, ties)
        idx = RankLib._order_idx(xs, order)
        out = [nil] * xs.length
        pos = 0
        dense = 0
        while pos < idx.length
          q = pos
          while q < idx.length && xs[idx[q]] == xs[idx[pos]]
            q += 1
          end
          dense += 1
          k = q - pos
          for t in (pos...q)
            if ties == 0
              r = (pos + 1).to_s
            elsif ties == 1
              r = dense.to_s
            elsif ties == 2
              v2 = 2 * (pos + 1) + k - 1
              r = format('%d.%d', v2 / 2, (v2 % 2 != 0) ? 5 : 0)
            else
              r = (t + 1).to_s
            end
            out[idx[t]] = r
          end
          pos = q
        end
        return [out, idx]
      end

      # n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）と Σ(x−x0)。
      def self._ss(xs)
        n = xs.length
        t = q = 0
        for x in Bz::Py.iter(xs)
          r = x - xs[0]
          t += r
          q += r * r
        end
        return [n * q - t * t, t]
      end

      # 順位づけ（ranking.rank.*）。
      class Rank
        def self.rank(values, order, ties)
          xs, _ = Sc.parse_dlist(values)
          o, t = RankLib._need01(order), RankLib._need_ties(ties)
          return RankLib._ranks(xs, o, t)[0]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RANK_RANK, [values, order, ties])
          raise
        end

        def self.rank_table(table, order, ties)
          rows = Sc.need_rows(table)
          o, t = RankLib._need01(order), RankLib._need_ties(ties)
          xs, _ = RankLib._col_dec(rows, 1)
          rk, idx = RankLib._ranks(xs, o, t)
          return idx.map { |i| [rows[i][0], rows[i][1], rk[i]] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RANK_RANK_TABLE, [table, order, ties])
          raise
        end

        def self.top_n(table, n, order, with_ties)
          rows = Sc.need_rows(table)
          if n < 0
            raise Bz.invalid(nil, '件数が負です', error_code: ErrorCodes::TOP_N_NEGATIVE)
          end
          if n > Sc::N_MAX
            raise Bz.range_error('件数が多すぎます', error_code: ErrorCodes::TOP_N_TOO_LARGE)
          end
          o = RankLib._need01(order)
          xs, _ = RankLib._col_dec(rows, 1)
          rk, idx = RankLib._ranks(xs, o, 0)
          if n == 0 || rows.empty?
            return []
          end
          cut = [n, idx.length].min
          if Bz::Py.t(with_ties)
            while cut < idx.length && xs[idx[cut]] == xs[idx[cut - 1]]
              cut += 1
            end
          end
          return Bz::Py.slice(idx, nil, cut).map { |i| [rk[i], rows[i][0], rows[i][1]] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RANK_TOP_N, [table, n, order, with_ties])
          raise
        end

        def self.percent_rank(values, value, digits, mode)
          xs, s_u = Sc.parse_dlist(values)
          vm, vs = Sc.parse_dec(value)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          s2_u = [s_u, vs].max
          xs2 = Sc.realign(xs, s_u, s2_u)
          v2 = Sc.rescale(vm, vs, s2_u)
          n = xs2.length
          if n < 2 || !xs2.include?(v2)
            return nil
          end
          less = xs2.select { |x| x < v2 }.map { |x| 1 }.sum
          return Sc.fmt_dec(Sc.scaled_div(less * 100, n - 1, 0, d, m), d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RANK_PERCENT_RANK, [values, value, digits, mode])
          raise
        end

        def self.deviation_score(values, digits, mode)
          xs, _ = Sc.parse_dlist(values)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          n = xs.length
          if n == 0
            return []
          end
          w, tt = RankLib._ss(xs)
          out = []
          base = 50 * Sc.pow10(d)
          for x in xs
            if w == 0
              out << Sc.fmt_dec(base, d)
              next
            end
            dev = n * (x - xs[0]) - tt  # n·x − Σx（桁数 S のまま）。dev² は最大約 10^41（137 ビット）
            v = Sc.sqrt_ratio_round(dev * dev, w, d + 1, m)
            out << Sc.fmt_ans(base + ((dev < 0) ? -v : v), d)
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RANK_DEVIATION_SCORE, [values, digits, mode])
          raise
        end
      end

      # spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。
      def self._pct2(sp, name)
        mm, sc = Sc.s_dec(sp, name)
        if sc > 2
          raise Bz.invalid(name, '小数点以下は 2 桁までです', error_code: ErrorCodes::PERCENT_TOO_MANY_DECIMALS)
        end
        return mm * 10 ** (2 - sc)
      end

      def self._pct2_arg(s)
        mm, sc = Sc.parse_dec(s)
        if sc > 2
          raise Bz.invalid(nil, '小数点以下は 2 桁までです', error_code: ErrorCodes::PERCENT_TOO_MANY_DECIMALS)
        end
        return mm * 10 ** (2 - sc)
      end

      ABC_KNOWN = ['a', 'b', 'edge', 'digits', 'mode']
      # ABC 分析（ranking.abc.*）。
      class Abc
        def self.classify(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, ABC_KNOWN, ['a', 'b'])
          a100 = RankLib._pct2(sp, 'a')  # 境目は会社・業界ごとに違うので既定値を持たない
          b100 = RankLib._pct2(sp, 'b')
          if !(0 < a100 && a100 < b100 && b100 <= 10000)
            raise Bz.invalid('b', '境目は 0 < a < b <= 100 です', error_code: ErrorCodes::BAD_ABC_BOUNDARY)
          end
          edge = Bz.spec_int(sp, 'edge', 0, 1, 0)
          d = Bz.spec_int(sp, 'digits', 0, Sc::DIG_FRAC, 2)
          m = Bz.spec_int(sp, 'mode', 0, 3, 1)
          xs, s_u = RankLib._col_dec(rows, 1)
          if xs.any? { |x| x < 0 }
            raise Bz.invalid(nil, '金額が負です', error_code: ErrorCodes::NEGATIVE_AMOUNT)
          end
          if rows.empty?
            return []
          end
          total = xs.sum
          if total == 0
            raise Bz.invalid(nil, '合計が 0 です', error_code: ErrorCodes::TOTAL_ZERO)
          end
          idx = Bz::Py.sorted((0...xs.length), ->(i) { [-xs[i], i] }, false)
          out = []
          cum = 0
          for i, rk_i0 in idx.each_with_index
            rk = rk_i0 + 1
            before = cum
            cum += xs[i]
            ref = (edge == 0) ? cum : before
            lhs = ref * 10000
            if edge == 0
              cls = (lhs <= a100 * total) ? 'A' : (lhs <= b100 * total) ? 'B' : 'C'
            else
              cls = (lhs < a100 * total) ? 'A' : (lhs < b100 * total) ? 'B' : 'C'
            end
            share = Sc.scaled_div(xs[i] * 100, total, 0, d, m)
            cs = Sc.scaled_div(cum * 100, total, 0, d, m)
            out << [rk.to_s, rows[i][0], Sc.fmt_dec(xs[i], s_u), Sc.fmt_dec(share, d), Sc.fmt_dec(cs, d), cls]
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ABC_CLASSIFY, [table, spec])
          raise
        end

        def self.summary(result, digits, mode)
          rows = Sc.need_rows(result)
          d, m = Sc.p_digits(digits), Sc.p_mode(mode)
          xs, s_u = RankLib._col_dec(rows, 2)
          for r in rows
            if r.length < 6 || !['A', 'B', 'C'].include?(r[5])
              raise Bz.invalid(nil, 'classify の結果の形ではありません', error_code: ErrorCodes::BAD_CLASSIFY_RESULT)
            end
          end
          cnt = { 'A' => 0, 'B' => 0, 'C' => 0 }
          amt = { 'A' => 0, 'B' => 0, 'C' => 0 }
          total = 0
          for r, x in Bz::Py.zip(rows, xs)
            cnt[r[5]] += 1
            amt[r[5]] += x
            total += x
          end
          if total == 0
            return nil
          end
          return 'ABC'.chars.map { |c| [c, cnt[c].to_s, Sc.fmt_ans(amt[c], s_u), Sc.fmt_dec(Sc.scaled_div(amt[c] * 100, total, 0, d, m), d)] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ABC_SUMMARY, [result, digits, mode])
          raise
        end

        def self.pareto_count(values, pct)
          xs, _ = Sc.parse_dlist(values)
          p_ = RankLib._pct2_arg(pct)
          if !(0 < p_ && p_ <= 10000)
            raise Bz.invalid(nil, '累積構成比は 0 より大きく 100 以下です', error_code: ErrorCodes::BAD_PARETO_PERCENT)
          end
          if xs.any? { |x| x < 0 }
            raise Bz.invalid(nil, '金額が負です', error_code: ErrorCodes::NEGATIVE_AMOUNT)
          end
          total = xs.sum
          if total == 0
            return nil
          end
          cum = 0
          for x, k_i0 in Bz::Py.sorted(xs, nil, true).each_with_index
            k = k_i0 + 1
            cum += x
            if cum * 10000 >= p_ * total
              return k
            end
          end
          return xs.length  # nocov: p_ が 10000 以下なら累計が合計に届いた時点で上の return に入る
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ABC_PARETO_COUNT, [values, pct])
          raise
        end
      end
    end
  end
end
