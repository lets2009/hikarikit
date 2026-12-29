# frozen_string_literal: true

module HikariKit
  module DatesTerms
    # 繰り返しの予定（関数 id dates.terms.recur_next）。
    module Recur
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      U = Util
      E = HikariKit::DatesCalendar::Engine

      REC_COMMON = %w[type include adjust].freeze
      REC_KEYS = {
        'daily' => %w[interval],
        'weekly' => %w[interval weekday],
        'monthly_day' => %w[interval day short],
        'monthly_end' => %w[interval],
        'monthly_nth' => %w[interval nth weekday],
        'monthly_bd' => %w[interval nth],
        'yearly' => %w[interval month day short]
      }.freeze
      REC_INTERVAL_MAX = { 'daily' => 3700, 'weekly' => 520, 'monthly_day' => 120, 'monthly_end' => 120,
                           'monthly_nth' => 120, 'monthly_bd' => 120, 'yearly' => 100 }.freeze
      WD = %w[mon tue wed thu fri sat sun].freeze
      REC_SCAN_LIMIT = 200_000
      REC_BACK = 62
      # カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）
      REC_BD_BUDGET = 300_000

      module_function

      def parse_rule(rule)
        allowed = REC_COMMON.dup
        REC_KEYS.each_value { |ks| allowed.concat(ks) }
        spec = B.parse_spec(rule, allowed.uniq)
        typ = spec['type']
        raise B.invalid('type', error_code: ErrorCodes::BAD_RULE) unless REC_KEYS.key?(typ)

        spec.each_key { |k| raise B.invalid(k, error_code: ErrorCodes::SPEC_KEY_NOT_ALLOWED) if !REC_COMMON.include?(k) && !REC_KEYS[typ].include?(k) }
        r = { 'type' => typ }
        r['interval'] = B.spec_int(spec, 'interval', 1, REC_INTERVAL_MAX[typ], 1)
        r['include'] = B.spec_int(spec, 'include', 0, 1, 0)
        r['adjust'] = B.spec_int(spec, 'adjust', 0, 4, 0)
        if REC_KEYS[typ].include?('short')
          sh = spec.fetch('short', 'clip')
          raise B.invalid('short', error_code: ErrorCodes::BAD_RULE) unless %w[clip skip].include?(sh)

          r['short'] = sh
        end
        if typ == 'weekly'
          raise B.invalid('weekday', error_code: ErrorCodes::BAD_RULE) unless spec.key?('weekday')

          items = B.split_all(spec['weekday'], ',')
          raise B.invalid('weekday', error_code: ErrorCodes::BAD_RULE) if items.any? { |t| !WD.include?(t) }

          r['weekday'] = items.map { |t| WD.index(t) + 1 }.uniq.sort
        end
        r['day'] = B.spec_int(spec, 'day', 1, 31) if typ == 'monthly_day'
        if typ == 'monthly_nth'
          nth = B.spec_int(spec, 'nth', -5, 5)
          raise B.invalid('nth', error_code: ErrorCodes::BAD_RULE) if nth.zero?

          r['nth'] = nth
          wd = spec['weekday']
          raise B.invalid('weekday', error_code: ErrorCodes::BAD_RULE) unless WD.include?(wd)

          r['weekday'] = WD.index(wd) + 1
        end
        if typ == 'monthly_bd'
          nth = B.spec_int(spec, 'nth', -23, 23)
          raise B.invalid('nth', error_code: ErrorCodes::BAD_RULE) if nth.zero?

          r['nth'] = nth
        end
        if typ == 'yearly'
          r['month'] = B.spec_int(spec, 'month', 1, 12)
          r['day'] = B.spec_int(spec, 'day', 1, 31)
          raise B.invalid('day', error_code: ErrorCodes::BAD_RULE) if r['day'] > C.dim(2000, r['month'])
        end
        r
      end

      # anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に yield する。9999-12-31 を超えたら終わり
      def each_candidate(r, anchor, lo, cal)
        typ = r['type']
        itv = r['interval']
        scans = 0
        if typ == 'daily'
          k = [0, -((anchor - lo) / itv)].max
          loop do
            c = anchor + k * itv
            return if c > C::MAX_ORD

            yield c
            k += 1
          end
        end
        if typ == 'weekly'
          w0 = anchor - (C.iso_wd(anchor) - 1)
          step = 7 * itv
          k = [0, (lo - w0) / step].max
          loop do
            base = w0 + k * step
            return if base > C::MAX_ORD

            r['weekday'].each do |wd|
              c = base + wd - 1
              next unless c >= anchor && c >= lo
              return if c > C::MAX_ORD

              yield c
            end
            k += 1
          end
        end
        ay, am, = C.from_ord(anchor)
        if typ == 'yearly'
          k = [0, (C.from_ord(lo)[0] - ay) / itv].max
          loop do
            y = ay + k * itv
            return if y > 9999

            scans += 1
            raise B.range_error('探す範囲が広すぎます', error_code: ErrorCodes::SEARCH_TOO_WIDE) if scans > REC_SCAN_LIMIT

            mo = r['month']
            d = r['day']
            if d <= C.dim(y, mo)
              c = C.to_ord(y, mo, d)
            elsif r['short'] == 'clip'
              c = C.to_ord(y, mo, C.dim(y, mo))
            else
              c = nil
            end
            yield c if !c.nil? && c >= anchor && c >= lo
            k += 1
          end
        end
        idx0 = ay * 12 + am - 1
        ly, lm, = C.from_ord(lo)
        k = [0, (ly * 12 + lm - 1 - idx0) / itv].max
        loop do
          y, m = (idx0 + k * itv).divmod(12)
          m += 1
          return if y > 9999

          scans += 1
          raise B.range_error('探す範囲が広すぎます', error_code: ErrorCodes::SEARCH_TOO_WIDE) if scans > REC_SCAN_LIMIT

          dm = C.dim(y, m)
          c = nil
          case typ
          when 'monthly_day'
            if r['day'] <= dm
              c = C.to_ord(y, m, r['day'])
            elsif r['short'] == 'clip'
              c = C.to_ord(y, m, dm)
            end
          when 'monthly_end'
            c = C.to_ord(y, m, dm)
          when 'monthly_nth'
            nth = r['nth']
            wd = r['weekday']
            if nth.positive?
              first = C.to_ord(y, m, 1)
              day = 1 + (wd - C.iso_wd(first)) % 7 + (nth - 1) * 7
            else
              last = C.to_ord(y, m, dm)
              day = dm - (C.iso_wd(last) - wd) % 7 - (-nth - 1) * 7
            end
            c = C.to_ord(y, m, day) if day >= 1 && day <= dm
          else # monthly_bd
            begin
              c = cal.nth_bd(y, m, r['nth'])
            rescue HikariKit::Dates::DateError => e
              raise unless e.kind == :invalid
            end
          end
          yield c if !c.nil? && c >= anchor && c >= lo
          k += 1
        end
      end

      # カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める
      class Budget
        C = HikariKit::DatesCalc::Core
        E = HikariKit::DatesCalendar::Engine

        def initialize(cal)
          @cal = cal
          @n = 0
        end

        def bd?(d)
          @n += 1
          raise HikariKit::Bizcore.range_error('カレンダーを調べる回数が多すぎます', error_code: ErrorCodes::SEARCH_TOO_WIDE) if @n > REC_BD_BUDGET

          E.bd?(@cal, d)
        end

        def step(d, direction)
          c = d
          C::LIST_LIMIT.times do
            c += direction
            raise HikariKit::Bizcore.range_error(error_code: HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if c < C::MIN_ORD || c > C::MAX_ORD

            return c if bd?(c)
          end
          raise HikariKit::Bizcore.range_error(error_code: HikariKit::DatesCalendar::ErrorCodes::NO_BUSINESS_DAY_IN_LIMIT)
        end

        def adjust(d, mode)
          return d if mode.zero? || bd?(d)
          return step(d, 1) if mode == 1
          return step(d, -1) if mode == 2

          ym = C.from_ord(d)[0, 2]
          if mode == 3
            f = step(d, 1)
            return C.from_ord(f)[0, 2] == ym ? f : step(d, -1)
          end
          p = step(d, -1)
          C.from_ord(p)[0, 2] == ym ? p : step(d, 1)
        end

        def nth_bd(y, m, k)
          raise C.invalid('n が 0 です', error_code: HikariKit::Dates::ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS) if k.zero?

          days = E.month_days(y, m).to_a
          days.reverse! if k.negative?
          c = 0
          days.each do |d|
            next unless bd?(d)

            c += 1
            return d if c == k.abs
          end
          raise C.invalid('その月に無い営業日です', error_code: HikariKit::Dates::ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS)
        end
      end

      # 規則 rule（type=monthly_nth;nth=2;weekday=tue など）の予定を、起点 anchor から数えて from_date より後
      # （include=1 ならその日も）の n 件（1〜3700）返す
      def recur_next(rule, anchor, from_date, n, calendar)
        r = parse_rule(rule)
        raise B.invalid(nil, '個数は 1 以上です', error_code: ErrorCodes::BAD_COUNT) if n < 1
        raise B.range_error('個数は 3700 までです', error_code: B::ErrorCodes::TOO_MANY_ITEMS) if n > U::LIST_LIMIT

        cal = Budget.new(U.parse_calendar(calendar))
        a = C.ord_of(anchor)
        f = C.ord_of(from_date)
        lo = [a, f + (r['include'].zero? ? 1 : 0)].max
        raw_lo = [a, lo - REC_BACK].max
        out = []
        last = 0
        each_candidate(r, a, raw_lo, cal) do |c|
          adj = cal.adjust(c, r['adjust'])
          next if adj <= last

          last = adj
          if adj >= lo
            out << C.date_of(adj)
            return out if out.length == n
          end
        end
        raise B.range_error('予定が 9999-12-31 までに足りません', error_code: HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_RECUR_NEXT, [rule, anchor, from_date, n, calendar])
        raise
      end
    end
  end
end
