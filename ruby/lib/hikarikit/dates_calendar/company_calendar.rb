# frozen_string_literal: true

module HikariKit
  module DatesCalendar
    C = HikariKit::DatesCalc::Core
    E = CalendarError

    # 読み込んだカレンダーの定義
    class Cal
      attr_accessor :base, :weekly, :nth, :yearly, :holiday, :dates, :work, :text, :uses_holiday

      def initialize
        @base = 'none'
        @weekly = [] # ISO の曜日
        @nth = [] # [n, 曜日]
        @yearly = [] # [[月, 日], [月, 日]]
        @holiday = 'none'
        @dates = [] # [通日, 通日]
        @work = []
        @text = ''
        @uses_holiday = false
      end
    end

    # 会社のカレンダーの内部の処理（定義の読み取り・営業日の判定・営業時間）
    module Engine
      WS = " \t\r\n　"
      CAL_WD = %w[mon tue wed thu fri sat sun].freeze
      CAL_NAMES = %w[base weekly nth yearly holiday dates work].freeze
      CAL_BASES = %w[none std bank gov].freeze
      NTH_HEADS = %w[1 2 3 4 5 -1 -2 -3 -4 -5].freeze
      CACHE = {}

      module_function

      # 空の文字列は [''] にする（Ruby の split は空の文字列を [] にするため）。末尾の空の部分も残す。
      def spl(s, sep)
        s.empty? ? [''] : s.split(sep, -1)
      end

      def items(value)
        value.empty? ? [] : spl(value, ',')
      end

      def parse_md(t, name, idx)
        raise E.invalid_at("#{name}:#{idx}", error_code: ErrorCodes::BAD_YEARLY_ITEM) unless t.length == 5 && t[2] == '-' && C.isdig(t[0, 2]) && C.isdig(t[3, 2])

        m = t[0, 2].to_i
        d = t[3, 2].to_i
        raise E.invalid_at("#{name}:#{idx}", error_code: ErrorCodes::BAD_YEARLY_ITEM) if m < 1 || m > 12 || d < 1 || d > C.dim(2000, m) # 2/29 は書いてよい

        [m, d]
      end

      def parse_date_item(t, name, idx)
        parts = spl(t, '..')
        raise E.invalid_at("#{name}:#{idx}", error_code: ErrorCodes::BAD_DATE_ITEM) if parts.length > 2

        begin
          a = C.parse_iso(parts[0])
          b = parts.length == 1 ? a : C.parse_iso(parts[1])
        rescue HikariKit::DatesCalc::DateError
          raise E.invalid_at("#{name}:#{idx}", error_code: ErrorCodes::BAD_DATE_ITEM)
        end
        raise E.invalid_at("#{name}:#{idx}", error_code: ErrorCodes::BAD_DATE_ITEM) if a > b

        [a, b]
      end

      def fmt_md(t)
        format('%02d-%02d', t[0], t[1])
      end

      # カレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは INVALID@名前。
      # 値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
      def parse_calendar_uncached(text)
        cal = Cal.new
        s = text.gsub(/[ \t\r\n　]/, '')
        seen = []
        spl(s, ';').each do |seg|
          next if seg.empty?

          name, eq, value = seg.partition('=')
          raise E.invalid_at(name, error_code: ErrorCodes::UNKNOWN_OR_DUPLICATE_NAME) unless CAL_NAMES.include?(name)
          raise E.invalid_at(name, error_code: ErrorCodes::UNKNOWN_OR_DUPLICATE_NAME) if seen.include?(name)

          seen << name
          raise E.invalid_at(name, error_code: ErrorCodes::MISSING_EQUALS) if eq.empty?

          case name
          when 'base'
            raise E.invalid_at(name, error_code: ErrorCodes::BAD_BASE_OR_HOLIDAY) unless CAL_BASES.include?(value)

            cal.base = value
          when 'holiday'
            raise E.invalid_at(name, error_code: ErrorCodes::BAD_BASE_OR_HOLIDAY) unless %w[jp none].include?(value)

            cal.holiday = value
          when 'weekly'
            got = []
            items(value).each_with_index do |t, i|
              raise E.invalid_at("weekly:#{i + 1}", error_code: ErrorCodes::BAD_WEEKLY_OR_NTH) unless CAL_WD.include?(t)

              got << CAL_WD.index(t) + 1
            end
            cal.weekly = got.uniq
          when 'nth'
            got = []
            items(value).each_with_index do |t, i|
              w = t.length >= 3 ? t[-3..] : t
              head = t.length >= 3 ? t[0...-3] : ''
              raise E.invalid_at("nth:#{i + 1}", error_code: ErrorCodes::BAD_WEEKLY_OR_NTH) unless CAL_WD.include?(w) && NTH_HEADS.include?(head)

              got << [head.to_i, CAL_WD.index(w) + 1]
            end
            cal.nth = got.uniq.sort_by { |n, w| [w, n] }
          when 'yearly'
            got = []
            items(value).each_with_index do |t, i|
              parts = spl(t, '..')
              raise E.invalid_at("yearly:#{i + 1}", error_code: ErrorCodes::BAD_YEARLY_ITEM) if parts.length > 2

              a = parse_md(parts[0], 'yearly', i + 1)
              b = parts.length == 1 ? a : parse_md(parts[1], 'yearly', i + 1)
              got << [a, b]
            end
            cal.yearly = got.uniq.sort
          else # dates / work
            got = []
            items(value).each_with_index { |t, i| got << parse_date_item(t, name, i + 1) }
            got = got.uniq.sort
            name == 'dates' ? cal.dates = got : cal.work = got
          end
        end
        cal.uses_holiday = cal.base != 'none' || cal.holiday == 'jp'
        # 決まった形
        parts = []
        parts << "base=#{cal.base}" if seen.include?('base')
        parts << "weekly=#{cal.weekly.sort.map { |w| CAL_WD[w - 1] }.join(',')}" unless cal.weekly.empty?
        parts << "nth=#{cal.nth.map { |n, w| "#{n}#{CAL_WD[w - 1]}" }.join(',')}" unless cal.nth.empty?
        unless cal.yearly.empty?
          parts << "yearly=#{cal.yearly.map { |a, b| a == b ? fmt_md(a) : "#{fmt_md(a)}..#{fmt_md(b)}" }.join(',')}"
        end
        parts << "holiday=#{cal.holiday}" if seen.include?('holiday')
        { 'dates' => cal.dates, 'work' => cal.work }.each do |nm, v|
          next if v.empty?

          parts << "#{nm}=#{v.map { |a, b| a == b ? C.fmt_date(a) : "#{C.fmt_date(a)}..#{C.fmt_date(b)}" }.join(',')}"
        end
        cal.text = parts.join(';')
        cal
      end

      # 定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。
      def parse_calendar(text)
        raise E.invalid_at unless text.is_a?(String)

        cal = CACHE[text]
        if cal.nil?
          cal = parse_calendar_uncached(text)
          CACHE.clear if CACHE.size >= 256
          CACHE[text] = cal
        end
        cal
      end

      def in_ranges?(n, rs)
        rs.any? { |a, b| a <= n && n <= b }
      end

      def closed_reason(cal, n)
        return nil if in_ranges?(n, cal.work) # 決め: work に当たれば祝日の範囲も見ずに営業日

        y, m, d = C.from_ord(n)
        raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if cal.uses_holiday && (y < C::HOL_MIN || y > C::HOL_MAX)

        w = C.iso_wd(n)
        if cal.base != 'none'
          return '土曜' if w == 6
          return '日曜' if w == 7
        end
        if cal.uses_holiday
          h = C.holiday_name(n)
          return h unless h.nil?
        end
        return '年末年始' if cal.base == 'bank' && ((m == 12 && d == 31) || (m == 1 && d <= 3))
        return '年末年始' if cal.base == 'gov' && ((m == 12 && d >= 29) || (m == 1 && d <= 3))
        return '毎週' if cal.weekly.include?(w)

        unless cal.nth.empty?
          k = (d - 1) / 7 + 1
          back = (C.dim(y, m) - d) / 7 + 1
          cal.nth.each do |nn, ww|
            next unless ww == w && (k == nn || back == -nn)
            return "第#{nn}#{C::WD_KANJI[w - 1]}曜" if nn.positive?
            return "最終#{C::WD_KANJI[w - 1]}曜" if nn == -1

            return "後ろから第#{-nn}#{C::WD_KANJI[w - 1]}曜"
          end
        end
        md = m * 100 + d
        cal.yearly.each do |a, b|
          am = a[0] * 100 + a[1]
          bm = b[0] * 100 + b[1]
          return '毎年' if am <= bm ? (am <= md && md <= bm) : (md >= am || md <= bm)
        end
        return '指定日' if in_ranges?(n, cal.dates)

        nil
      end

      def bd?(cal, n)
        closed_reason(cal, n).nil?
      end

      # n の次（direction=1）か前（-1）の営業日。LIST_LIMIT 日探して無ければ RANGE
      def step(cal, n, direction)
        c = n
        C::LIST_LIMIT.times do
          c += direction
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE) if c < C::MIN_ORD || c > C::MAX_ORD

          return c if bd?(cal, c)
        end
        raise C.range_error(error_code: ErrorCodes::NO_BUSINESS_DAY_IN_LIMIT)
      end

      def add_business_days(n, k, text)
        cal = parse_calendar(text)
        s = k >= 0 ? 1 : -1
        k.abs.times { n = step(cal, n, s) }
        n
      end

      def adjust(n, mode, text)
        raise E.invalid_at(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2, 3, 4].include?(mode) # 列挙の番号の誤りは、定義の誤りより先

        cal = parse_calendar(text)
        return n if mode.zero? || bd?(cal, n)
        return step(cal, n, 1) if mode == 1
        return step(cal, n, -1) if mode == 2

        ym = C.from_ord(n)[0, 2]
        if mode == 3
          f = step(cal, n, 1)
          return C.from_ord(f)[0, 2] == ym ? f : step(cal, n, -1)
        end
        p = step(cal, n, -1)
        C.from_ord(p)[0, 2] == ym ? p : step(cal, n, 1)
      end

      def count_business_days(a, b, text)
        cal = parse_calendar(text)
        sign = 1
        if a > b
          a, b = b, a
          sign = -1
        end
        c = 0
        (a..b).each { |n| c += 1 if bd?(cal, n) }
        c * sign
      end

      def list_business_days(a, b, text)
        cal = parse_calendar(text)
        out = []
        (a..b).each do |n|
          next unless bd?(cal, n)

          out << n
          raise C.range_error(error_code: HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if out.length > C::LIST_LIMIT
        end
        out
      end

      def list_closed_days(a, b, text)
        cal = parse_calendar(text)
        out = []
        (a..b).each do |n|
          r = closed_reason(cal, n)
          next if r.nil?

          out << [C.fmt_date(n), r]
          raise C.range_error(error_code: HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if out.length > C::LIST_LIMIT
        end
        out
      end

      def month_days(y, m)
        C.need_month(m)
        C.need_year(y)
        first = C.to_ord(y, m, 1)
        first...(first + C.dim(y, m))
      end

      def business_days_in_month(y, m, text)
        cal = parse_calendar(text)
        month_days(y, m).count { |n| bd?(cal, n) }
      end

      def nth_bd(cal, y, m, k)
        raise E.invalid_at(error_code: HikariKit::Dates::ErrorCodes::BAD_NTH_OR_MONTH) if k.zero?

        days = month_days(y, m).to_a
        days.reverse! if k.negative?
        c = 0
        days.each do |n|
          next unless bd?(cal, n)

          c += 1
          return n if c == k.abs
        end
        raise E.invalid_at(error_code: HikariKit::Dates::ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS)
      end

      # ---- 祝日の一覧
      def hol_rows(a, b)
        rows = []
        (a..b).each do |n|
          h = C.holiday_name(n)
          next if h.nil?

          rows << [C.fmt_date(n), h]
          raise C.range_error(error_code: HikariKit::DatesCalc::ErrorCodes::LIST_TOO_LONG) if rows.length > C::LIST_LIMIT
        end
        rows
      end

      def hol_list_year(y)
        raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if y < C::HOL_MIN || y > C::HOL_MAX

        hol_rows(C.to_ord(y, 1, 1), C.to_ord(y, 12, 31))
      end

      def hol_list_range(a, b)
        [a, b].each do |n|
          y = C.from_ord(n)[0]
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if y < C::HOL_MIN || y > C::HOL_MAX
        end
        hol_rows(a, b)
      end

      def hol_next_holiday(n)
        y = C.from_ord(n)[0]
        raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if y < C::HOL_MIN || y > C::HOL_MAX

        ((n + 1)..C.to_ord(C::HOL_MAX, 12, 31)).each do |c|
          h = C.holiday_name(c)
          return [C.fmt_date(c), h] unless h.nil?
        end
        raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE)
      end

      # ---- 営業時間

      # 営業時間の定義 `09:00-12:00,13:00-18:00` → [[開始の分, 終了の分], ...]。誤りは INVALID。
      # 決め: 空白は許さない（空白があれば INVALID）。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
      def parse_hours(text)
        raise E.invalid_at(error_code: ErrorCodes::BAD_HOURS) unless text.is_a?(String)
        raise E.invalid_at(error_code: ErrorCodes::BAD_HOURS) if text.empty?

        out = []
        spl(text, ',').each do |part|
          raise E.invalid_at(error_code: ErrorCodes::BAD_HOURS) unless part.length == 11 && part[5] == '-'

          a = hm(part[0, 5], false, error_code: ErrorCodes::BAD_HOURS)
          b = hm(part[6, 5], true, error_code: ErrorCodes::BAD_HOURS)
          raise E.invalid_at(error_code: ErrorCodes::BAD_HOURS) if a >= b || (!out.empty? && a < out[-1][1])

          out << [a, b]
        end
        out
      end

      def hm(t, allow24, error_code: nil)
        raise E.invalid_at(error_code: error_code) unless t.length == 5 && t[2] == ':' && C.isdig(t[0, 2]) && C.isdig(t[3, 2])

        h = t[0, 2].to_i
        mi = t[3, 2].to_i
        raise E.invalid_at(error_code: error_code) if mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24))

        h * 60 + mi
      end

      # `YYYY-MM-DD HH:MM` → [通日, 0 時からの分]。形の誤りは INVALID
      def parse_dt(s)
        raise E.invalid_at(error_code: ErrorCodes::BAD_DATETIME) unless s.is_a?(String) && s.length == 16 && s[10] == ' '

        [C.parse_iso(s[0, 10]), hm(s[11, 5], false, error_code: ErrorCodes::BAD_DATETIME)]
      end

      def fmt_dt(n, hm)
        if hm >= 1440
          n += 1
          hm -= 1440
          C.chk(n)
        end
        format('%s %02d:%02d', C.fmt_date(n), hm / 60, hm % 60)
      end

      def add_business_minutes(dt, minutes, hours, text)
        n, t = parse_dt(dt)
        raise E.invalid_at(error_code: ErrorCodes::NEGATIVE_MINUTES) if minutes.negative?

        periods = parse_hours(hours)
        cal = parse_calendar(text)
        day = n
        unless bd?(cal, day)
          day = step(cal, day, 1)
          t = 0
        end
        remaining = minutes
        loop do
          periods.each do |s, e|
            next if e <= t # もう終わった時間帯

            start = [s, t].max
            return fmt_dt(day, start + remaining) if remaining <= e - start

            remaining -= e - start
          end
          day = step(cal, day, 1)
          t = 0
        end
      end

      def business_minutes_between(fdt, tdt, hours, text)
        a = parse_dt(fdt)
        b = parse_dt(tdt)
        periods = parse_hours(hours)
        cal = parse_calendar(text)
        sign = 1
        if (a <=> b) > 0
          a, b = b, a
          sign = -1
        end
        total = 0
        (a[0]..b[0]).each do |n|
          next unless bd?(cal, n)

          lo = n == a[0] ? a[1] : 0
          hi = n == b[0] ? b[1] : 1440
          periods.each { |s, e| total += [0, [e, hi].min - [s, lo].max].max }
        end
        total * sign
      end
    end

    # 会社のカレンダー（関数 id dates.calendar.*）。最後の引数 calendar が定義の文字列。
    #
    # 定義の誤りは CalendarError（INVALID。where に場所）。祝日を使う定義（holiday=jp・base が std・bank・gov）は
    # 1955〜2099 年だけ（外は RANGE）。全部の日が休みの定義で営業日を探すときは、3,700 日探して見つからなければ RANGE。
    class Calendar
      # adjust の寄せ方（既存の Dates::Adjust と同じ番号）
      ADJUST_NONE = 0
      ADJUST_NEXT = 1
      ADJUST_PREV = 2
      ADJUST_NEXT_OR_PREV = 3 # 翌営業日（月をまたぐなら前営業日）
      ADJUST_PREV_OR_NEXT = 4 # 前営業日（月をまたぐなら翌営業日）

      class << self
        # 定義を検査して決まった形に並べ直す。誤りは CalendarError（where に場所）。
        def normalize(calendar)
          Engine.parse_calendar(calendar).text
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_NORMALIZE, [calendar])
          raise
        end

        def business_day?(date, calendar)
          n = C.ord_of(date)
          Engine.bd?(Engine.parse_calendar(calendar), n)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_IS_BUSINESS_DAY, [date, calendar])
          raise
        end

        # 休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら nil。
        def closed_reason(date, calendar)
          n = C.ord_of(date)
          Engine.closed_reason(Engine.parse_calendar(calendar), n)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_CLOSED_REASON, [date, calendar])
          raise
        end

        def next_business_day(date, calendar)
          n = C.ord_of(date)
          C.date_of(Engine.step(Engine.parse_calendar(calendar), n, 1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_NEXT_BUSINESS_DAY, [date, calendar])
          raise
        end

        def prev_business_day(date, calendar)
          n = C.ord_of(date)
          C.date_of(Engine.step(Engine.parse_calendar(calendar), n, -1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_PREV_BUSINESS_DAY, [date, calendar])
          raise
        end

        # n 営業日後（起点は数えない。n=0 は起点のまま、負なら前）。
        def add_business_days(date, n, calendar)
          C.date_of(Engine.add_business_days(C.ord_of(date), n, calendar))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_ADD_BUSINESS_DAYS, [date, n, calendar])
          raise
        end

        def adjust(date, mode, calendar)
          C.date_of(Engine.adjust(C.ord_of(date), mode, calendar))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_ADJUST, [date, mode, calendar])
          raise
        end

        # 両端を含む営業日数。from が後なら負。
        def count_business_days(from_date, to_date, calendar)
          Engine.count_business_days(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'), calendar)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_COUNT_BUSINESS_DAYS, [from_date, to_date, calendar])
          raise
        end

        def list_business_days(from_date, to_date, calendar)
          Engine.list_business_days(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'), calendar).map { |n| C.date_of(n) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_LIST_BUSINESS_DAYS, [from_date, to_date, calendar])
          raise
        end

        # 休みの日と理由の表 [[YYYY-MM-DD, 理由], ...]。
        def list_closed_days(from_date, to_date, calendar)
          Engine.list_closed_days(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'), calendar)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_LIST_CLOSED_DAYS, [from_date, to_date, calendar])
          raise
        end

        def business_days_in_month(year, month, calendar)
          Engine.business_days_in_month(year, month, calendar)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH, [year, month, calendar])
          raise
        end

        # 月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。
        def nth_business_day(year, month, n, calendar)
          C.date_of(Engine.nth_bd(Engine.parse_calendar(calendar), year, month, n))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_NTH_BUSINESS_DAY, [year, month, n, calendar])
          raise
        end

        def last_business_day(year, month, calendar)
          C.date_of(Engine.nth_bd(Engine.parse_calendar(calendar), year, month, -1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_LAST_BUSINESS_DAY, [year, month, calendar])
          raise
        end

        # 営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。hours は 09:00-12:00,13:00-18:00 の形。
        def add_business_minutes(datetime_text, minutes, hours, calendar)
          Engine.add_business_minutes(datetime_text, minutes, hours, calendar)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_ADD_BUSINESS_MINUTES, [datetime_text, minutes, hours, calendar])
          raise
        end

        # 2 つの日時の間の営業時間（分）。from が後なら負。
        def business_minutes_between(from_datetime, to_datetime, hours, calendar)
          Engine.business_minutes_between(from_datetime, to_datetime, hours, calendar)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN, [from_datetime, to_datetime, hours, calendar])
          raise
        end
      end
    end

    # 祝日の一覧（関数 id dates.holidays.list_year ほか）。1955〜2099 年だけ（外は RANGE）。
    class HolidayList
      class << self
        # その年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む）。
        def list_year(year)
          Engine.hol_list_year(year)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HOLIDAYS_LIST_YEAR, [year])
          raise
        end

        def list_range(from_date, to_date)
          Engine.hol_list_range(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HOLIDAYS_LIST_RANGE, [from_date, to_date])
          raise
        end

        # その日より後の最初の祝日（[YYYY-MM-DD, 名前]）。2099 年を超えるなら RANGE。
        def next_holiday(date)
          Engine.hol_next_holiday(C.ord_of(date))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HOLIDAYS_NEXT_HOLIDAY, [date])
          raise
        end
      end
    end
  end
end
