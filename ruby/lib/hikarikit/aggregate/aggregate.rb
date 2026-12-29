# frozen_string_literal: true

# aggregate.period・age・histogram・cross・group。

require 'set'
require_relative '../bizcore'
require_relative '../dates_terms'
require_relative '../dates_calc'

require_relative '../bizcore/py'

module HikariKit
  module Aggregate
    module AggregateLib
      Bz = HikariKit::Bizcore
      Sc = HikariKit::Bizcore::Scaled
      Dc = HikariKit::DatesCalc::Core

      SPAN_MAX = 36600  # 期間の一覧・欠けた期間の補いで数える日数の上限
      AGE_MAX = 200
      HIST_MAX = 10000
      ISO = /\A(?:([0-9]{4})-([0-9]{2})-([0-9]{2})\z)/.freeze
      # YYYY-MM-DD（ゼロ埋め・半角）→ date。形の誤り・存在しない日・0000 年は !INVALID。
      def self._pdate(s)
        m = s.is_a?(String) ? ISO.match(s) : nil
        if !Bz::Py.t(m)
          raise Bz.invalid(nil, '日付の形が不正です', error_code: HikariKit::DatesCalc::ErrorCodes::DATE_FORMAT)
        end
        begin
          return Bz::Py.date(Bz::Py.int(m[1]), Bz::Py.int(m[2]), Bz::Py.int(m[3]))
        rescue ArgumentError
          raise Bz.invalid(nil, '存在しない日付です', error_code: ComErrorCodes::NO_SUCH_DATE)
        end
      end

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

      # 月度は dates_terms と同じ答え（締め日 0〜31・0 と 31 は月末・naming 0 か 1）。
      def self._fiscal_month(d, closing, naming)
        return HikariKit::DatesTerms::Terms.fiscal_month(d, closing, naming)
      end

      PERIOD_KNOWN = ['start', 'closing', 'naming', 'fill']
      # 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
      # closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）。
      def self._period_args(spec, unit)
        sp = Bz.parse_spec(spec, PERIOD_KNOWN)
        if [3, 4, 5].include?(unit) && !sp.key?('start')
          raise Bz.invalid('start', 'start が必要です', error_code: Bz::ErrorCodes::SPEC_MISSING_NAME)
        end
        if unit == 7 && !sp.key?('closing')
          raise Bz.invalid('closing', 'closing が必要です', error_code: Bz::ErrorCodes::SPEC_MISSING_NAME)
        end
        start = Bz.spec_int(sp, 'start', 1, 12, 4)
        closing = Bz.spec_int(sp, 'closing', 0, 31, 31)
        naming = Bz.spec_int(sp, 'naming', 0, 1, 0)
        if unit == 7 && naming == 1 && closing > 28
          raise Bz.invalid('naming', 'naming=1 の締め日は 0〜28 です', error_code: ErrorCodes::BAD_NAMING_CLOSING)
        end
        fill = Bz.spec_int(sp, 'fill', 0, 1, 0)
        return [start, closing, naming, fill]
      end

      def self._need_unit(unit)
        if unit < 0 || unit > 7
          raise Bz.invalid(nil, '単位は 0〜7 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return unit
      end

      def self.period_label(d, unit, start, closing, naming)
        if unit == 0
          return d.iso8601
        end
        if unit == 1
          return format('%04d-W%02d', HikariKit::DatesCalc::DateCalc.iso_week_year(d), HikariKit::DatesCalc::DateCalc.iso_week(d))
        end
        if unit == 2
          return format('%04d-%02d', d.year, d.month)
        end
        if unit == 3
          return format('%04d-Q%d', HikariKit::DatesCalc::DateCalc.fiscal_year(d, start), HikariKit::DatesCalc::DateCalc.fiscal_quarter(d, start))
        end
        if unit == 4
          return format('%04d-H%d', HikariKit::DatesCalc::DateCalc.fiscal_year(d, start), HikariKit::DatesCalc::DateCalc.fiscal_half(d, start))
        end
        if unit == 5
          return format('%04d', HikariKit::DatesCalc::DateCalc.fiscal_year(d, start))
        end
        if unit == 6
          return format('%04d', d.year)
        end
        return AggregateLib._fiscal_month(d, closing, naming)
      end

      def self._all_labels(d1, d2, unit, start, closing, naming)
        n1, n2 = Dc.ord_of(d1), Dc.ord_of(d2)
        if n2 - n1 > SPAN_MAX
          raise Bz.range_error('期間が長すぎます', error_code: ErrorCodes::PERIOD_TOO_LONG)
        end
        seen = Set.new
        for n in (n1...n2 + 1)
          seen.add(AggregateLib.period_label(Dc.date_of(n), unit, start, closing, naming))
        end
        return seen.sort
      end

      # 期間の名前（aggregate.period.*）。
      class Period
        def self.period_of(date, unit, spec)
          d = AggregateLib._pdate(date)
          u = AggregateLib._need_unit(unit)
          start, closing, naming, _ = AggregateLib._period_args(spec, u)
          return AggregateLib.period_label(d, u, start, closing, naming)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PERIOD_PERIOD_OF, [date, unit, spec])
          raise
        end

        def self.list_periods(from_date, to_date, unit, spec)
          a, b = AggregateLib._pdate(from_date), AggregateLib._pdate(to_date)
          u = AggregateLib._need_unit(unit)
          start, closing, naming, _ = AggregateLib._period_args(spec, u)
          if a > b
            raise Bz.invalid(nil, '開始が終了より後です', error_code: HikariKit::DatesCalc::ErrorCodes::PERIOD_REVERSED)
          end
          return AggregateLib._all_labels(a, b, u, start, closing, naming)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PERIOD_LIST_PERIODS, [from_date, to_date, unit, spec])
          raise
        end

        def self.by_period(table, unit, spec)
          rows = Sc.need_rows(table)
          u = AggregateLib._need_unit(unit)
          start, closing, naming, fill = AggregateLib._period_args(spec, u)
          dates = []
          for r in rows
            if r.length < 2
              raise Bz.invalid(nil, '行の列が足りません', error_code: ErrorCodes::ROW_TOO_SHORT)
            end
            dates << AggregateLib._pdate(r[0])
          end
          xs, s_u = AggregateLib._col_dec(rows, 1)
          if rows.empty?
            return []
          end
          agg = {}
          for d, x in Bz::Py.zip(dates, xs)
            lab = AggregateLib.period_label(d, u, start, closing, naming)
            c, t = agg.fetch(lab, [0, 0])
            agg[lab] = [c + 1, t + x]
          end
          if fill != 0
            labs = AggregateLib._all_labels(dates.min, dates.max, u, start, closing, naming)
          else
            labs = agg.keys.to_a.sort
          end
          return labs.map { |lab| [lab, agg.fetch(lab, [0, 0])[0].to_s, Sc.fmt_ans(agg.fetch(lab, [0, 0])[1], s_u)] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PERIOD_BY_PERIOD, [table, unit, spec])
          raise
        end
      end

      def self._age(birth, on)
        a = on.year - birth.year
        if on.month * 100 + on.day < birth.month * 100 + birth.day
          a -= 1
        end
        return a
      end

      def self._need_band(width, open_from)
        if width < 1 || width > 100
          raise Bz.invalid(nil, '幅は 1〜100 です', error_code: ErrorCodes::BAD_BAND_WIDTH)
        end
        if open_from < 0 || open_from > AGE_MAX
          raise Bz.invalid(nil, 'まとめる年齢は 0〜200 です', error_code: ErrorCodes::BAD_OPEN_FROM)
        end
        if open_from > 0 && open_from % width != 0
          raise Bz.invalid(nil, 'まとめる年齢は幅の倍数です', error_code: ErrorCodes::BAD_OPEN_FROM)
        end
        nil
      end

      # 年齢階級（aggregate.age.*）。
      class Age
        def self.age_band(age, width, open_from)
          if age < 0
            raise Bz.invalid(nil, '年齢が負です', error_code: ErrorCodes::AGE_NEGATIVE)
          end
          if age > AGE_MAX
            raise Bz.range_error('年齢は 200 までです', error_code: ErrorCodes::AGE_TOO_LARGE)
          end
          AggregateLib._need_band(width, open_from)
          if open_from > 0 && age >= open_from
            return format('%d+', open_from)
          end
          lo = age / width * width
          return format('%d-%d', lo, lo + width - 1)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AGE_AGE_BAND, [age, width, open_from])
          raise
        end

        def self.by_age_band(births, asof, width, open_from)
          bs = Sc.need_list(births)
          on = AggregateLib._pdate(asof)
          AggregateLib._need_band(width, open_from)
          ds = bs.map { |b| AggregateLib._pdate(b) }
          if ds.any? { |d| d > on }
            raise Bz.invalid(nil, '基準日より後の生年月日があります', error_code: ErrorCodes::BIRTH_AFTER_BASE_DATE)
          end
          if ds.empty?
            return []
          end
          ages = ds.map { |d| AggregateLib._age(d, on) }
          if ages.max > AGE_MAX
            raise Bz.range_error('年齢は 200 までです', error_code: ErrorCodes::AGE_TOO_LARGE)
          end
          key = ages.map { |a| (open_from > 0 && a >= open_from) ? open_from : a / width * width }
          lo, hi = key.min, key.max
          cnt = {}
          for k in key
            cnt[k] = cnt.fetch(k, 0) + 1
          end
          out = []
          k = lo
          while k <= hi
            lab = (open_from > 0 && k >= open_from) ? format('%d+', open_from) : format('%d-%d', k, k + width - 1)
            out << [lab, cnt.fetch(k, 0).to_s]
            k += width
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AGE_BY_AGE_BAND, [births, asof, width, open_from])
          raise
        end
      end

      HIST_KNOWN = ['width', 'start', 'right']
      def self._class_index(x, w, st, right)
        q = x - st
        if right == 0
          return q / w
        end
        return -(-q / w) - 1
      end

      # 度数分布（aggregate.histogram.*）。
      class Histogram
        def self.bins(values, spec)
          xs, s_u = Sc.parse_dlist(values)
          sp = Bz.parse_spec(spec, HIST_KNOWN, ['width'])
          wm, ws = Sc.s_dec(sp, 'width')
          sm, ss = (sp.key?('start')) ? Sc.s_dec(sp, 'start') : [0, 0]
          right = Bz.spec_int(sp, 'right', 0, 1, 0)
          if wm <= 0
            raise Bz.invalid('width', '階級の幅は正です', error_code: ErrorCodes::BAD_CLASS_WIDTH)
          end
          if xs.empty?
            return []
          end
          sh = [s_u, ws, ss].max
          xs2 = Sc.realign(xs, s_u, sh)
          w = Sc.rescale(wm, ws, sh)
          st = Sc.rescale(sm, ss, sh)
          ks = xs2.map { |x| AggregateLib._class_index(x, w, st, right) }
          k0, k1 = ks.min, ks.max
          if k1 - k0 + 1 > HIST_MAX
            raise Bz.range_error('階級が多すぎます', error_code: ErrorCodes::TOO_MANY_CLASSES)
          end
          cnt = {}
          for k in ks
            cnt[k] = cnt.fetch(k, 0) + 1
          end
          out = []
          for k in (k0...k1 + 1)
            lo = st + k * w
            out << [Sc.fmt_ans(lo, sh), Sc.fmt_ans(lo + w, sh), cnt.fetch(k, 0).to_s]
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HISTOGRAM_BINS, [values, spec])
          raise
        end

        def self.class_of(value, width, start, right)
          vm, vs = Sc.parse_dec(value)
          wm, ws = Sc.parse_dec(width)
          sm, ss = Sc.parse_dec(start)
          if right < 0 || right > 1
            raise Bz.invalid(nil, 'right は 0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
          end
          if wm <= 0
            raise Bz.invalid(nil, '階級の幅は正です', error_code: ErrorCodes::BAD_CLASS_WIDTH)
          end
          sh = [vs, ws, ss].max
          x = Sc.rescale(vm, vs, sh)
          w = Sc.rescale(wm, ws, sh)
          st = Sc.rescale(sm, ss, sh)
          k = AggregateLib._class_index(x, w, st, right)
          lo = st + k * w
          return [Sc.fmt_ans(lo, sh), Sc.fmt_ans(lo + w, sh)]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HISTOGRAM_CLASS_OF, [value, width, start, right])
          raise
        end
      end

      CROSS_KNOWN = ['agg', 'order', 'total', 'label']
      GROUP_KNOWN = ['order', 'digits', 'mode']
      def self._order_keys(keys_in_order, order)
        return (order == 'first') ? Bz::Py.iter(keys_in_order).to_a.dup : Bz::Py.iter(keys_in_order).to_a.sort
      end

      # クロス集計（aggregate.cross.*）。
      class Cross
        def self.crosstab(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, CROSS_KNOWN)
          agg = sp.fetch('agg', 'sum')
          order = sp.fetch('order', 'first')
          total = Bz.spec_int(sp, 'total', 0, 1, 0)
          label = sp.fetch('label', '合計')
          if !['sum', 'count'].include?(agg)
            raise Bz.invalid('agg', 'agg は sum か count です', error_code: ErrorCodes::BAD_AGG)
          end
          if !['first', 'asc'].include?(order)
            raise Bz.invalid('order', 'order は first か asc です', error_code: ErrorCodes::BAD_ORDER)
          end
          for r in rows
            if r.length < ((agg == 'sum') ? 3 : 2)
              raise Bz.invalid(nil, '行の列が足りません', error_code: ErrorCodes::ROW_TOO_SHORT)
            end
          end
          if agg == 'sum'
            xs, s_u = AggregateLib._col_dec(rows, 2)
          else
            xs, s_u = [0] * rows.length, 0
          end
          if rows.empty?
            return []
          end
          rk, ck_ = {}, {}
          for r in rows
            (rk[r[0]] ||= true)
            (ck_[r[1]] ||= true)
          end
          rkeys = AggregateLib._order_keys(rk, order)
          ckeys = AggregateLib._order_keys(ck_, order)
          cell = {}
          for r, x in Bz::Py.zip(rows, xs)
            key = [r[0], r[1]]
            cell[key] = cell.fetch(key, 0) + ((agg == 'sum') ? x : 1)
          end
          f = lambda do |v|
            return (agg == 'sum') ? Sc.fmt_ans(v, s_u) : Sc.ck(v).to_s
          end
          out = [[''] + ckeys + ((total != 0) ? [label] : [])]
          coltot = [0] * ckeys.length
          grand = 0
          for rkey in rkeys
            line = [rkey]
            rt = 0
            for ckey, j in ckeys.each_with_index
              v = cell.fetch([rkey, ckey], 0)
              line << f.call(v)
              rt += v
              coltot[j] += v
            end
            grand += rt
            if total != 0
              line << f.call(rt)
            end
            out << line
          end
          if total != 0
            out << [label] + coltot.map { |v| f.call(v) } + [f.call(grand)]
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CROSS_CROSSTAB, [table, spec])
          raise
        end
      end

      # キーごとの集計（aggregate.group.*）。
      class Group
        def self.group_by(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, GROUP_KNOWN)
          order = sp.fetch('order', 'first')
          d = Bz.spec_int(sp, 'digits', 0, Sc::DIG_FRAC, 2)
          m = Bz.spec_int(sp, 'mode', 0, 3, 1)
          if !['first', 'asc'].include?(order)
            raise Bz.invalid('order', 'order は first か asc です', error_code: ErrorCodes::BAD_ORDER)
          end
          xs, s_u = AggregateLib._col_dec(rows, 1)
          if rows.empty?
            return []
          end
          g = {}
          for r, x in Bz::Py.zip(rows, xs)
            (g[r[0]] ||= []) << x
          end
          out = []
          for key in AggregateLib._order_keys(g, order)
            v = g[key]
            t = Bz::Py.iter(v).sum
            out << [key, v.length.to_s, Sc.fmt_ans(t, s_u), Sc.fmt_dec(Bz::Py.iter(v).min, s_u), Sc.fmt_dec(Bz::Py.iter(v).max, s_u), Sc.fmt_dec(Sc.scaled_div(t, v.length, s_u, d, m), d)]
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_GROUP_GROUP_BY, [table, spec])
          raise
        end
      end
    end
  end
end
