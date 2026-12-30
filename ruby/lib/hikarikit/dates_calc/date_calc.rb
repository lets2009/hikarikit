# frozen_string_literal: true

module HikariKit
  module DatesCalc
    # 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
    # （関数 id dates.calc.*・dates.wareki.era_*・dates.ages.school_grade）
    #
    # 日付は Date で受け渡す。範囲は 0001-01-01〜9999-12-31（外は RANGE）。
    # 列挙の番号（曜日の番号・月末の扱いなど）の誤りは INVALID。例外は HikariKit::Dates::DateError。
    # 仕様は 説明書_日付の拡充モジュール.md。
    class DateCalc
      C = Core

      # 曜日の番号の付け方
      WEEKDAY_ISO = 0 # 1=月 … 7=日
      WEEKDAY_SUN0 = 1 # 0=日 … 6=土
      # 曜日の名前の書式
      NAME_SHORT = 0 # 月
      NAME_LONG = 1 # 月曜日
      NAME_EN3 = 2 # Mon
      NAME_EN = 3 # Monday
      # 月末の扱い
      END_CLAMP = 0 # 丸める（1/31+1か月→2/28）
      END_OVERFLOW = 1 # あふれる（1/31+1か月→3/3）
      END_KEEP = 2 # 月末を保つ（2/28+1か月→3/31）
      # 2/29 の扱い
      LEAP_FEB28 = 0
      LEAP_MAR1 = 1
      # 週の始まり
      WEEK_MON = 0
      WEEK_SUN = 1

      STEMS = '甲乙丙丁戊己庚辛壬癸'
      BRANCHES = '子丑寅卯辰巳午未申酉戌亥'

      class << self
        # ---------------------------------------------------------------- 曜日

        # 曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。
        def weekday(date, style = 0)
          w = C.iso_wd(C.ord_of(date))
          return w if style == 0
          return w % 7 if style == 1

          raise C.invalid('style は 0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_WEEKDAY, [date, style])
          raise
        end

        # 曜日の名前。style 0 `月`・1 `月曜日`・2 `Mon`・3 `Monday`。
        def weekday_name(date, style = 0)
          w = C.iso_wd(C.ord_of(date)) - 1
          case style
          when 0 then C::WD_KANJI[w]
          when 1 then "#{C::WD_KANJI[w]}曜日"
          when 2 then C::WD_EN3[w]
          when 3 then C::WD_EN[w]
          else raise C.invalid('style は 0〜3 です', error_code: ComErrorCodes::BAD_ENUM)
          end
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_WEEKDAY_NAME, [date, style])
          raise
        end

        def weekend?(date)
          C.iso_wd(C.ord_of(date)) >= 6
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_IS_WEEKEND, [date])
          raise
        end

        # その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。
        def next_weekday(date, weekday, include = false)
          n = C.ord_of(date)
          raise C.invalid('曜日は 1〜7 です', error_code: ComErrorCodes::BAD_ENUM) if weekday < 1 || weekday > 7

          delta = (weekday - C.iso_wd(n)) % 7
          delta = 7 if delta.zero? && !include
          C.date_of(n + delta)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_NEXT_WEEKDAY, [date, weekday, include])
          raise
        end

        def prev_weekday(date, weekday, include = false)
          n = C.ord_of(date)
          raise C.invalid('曜日は 1〜7 です', error_code: ComErrorCodes::BAD_ENUM) if weekday < 1 || weekday > 7

          delta = (C.iso_wd(n) - weekday) % 7
          delta = 7 if delta.zero? && !include
          C.date_of(n - delta)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_PREV_WEEKDAY, [date, weekday, include])
          raise
        end

        # 第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。
        def nth_weekday(year, month, n, weekday)
          C.need_month(month)
          raise C.invalid('n か曜日が範囲外です', error_code: ErrorCodes::BAD_NTH_OR_WEEKDAY) if weekday < 1 || weekday > 7 || n.zero? || n > 5 || n < -5

          C.need_year(year)
          first = C.to_ord(year, month, 1)
          dm = C.dim(year, month)
          day = if n.positive?
                  1 + (weekday - C.iso_wd(first)) % 7 + 7 * (n - 1)
                else
                  dm - (C.iso_wd(first + dm - 1) - weekday) % 7 - 7 * (-n - 1)
                end
          raise C.invalid('その月に該当の日がありません', error_code: ErrorCodes::NO_SUCH_WEEKDAY_IN_MONTH) if day < 1 || day > dm

          C.date_of(first + day - 1)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_NTH_WEEKDAY, [year, month, n, weekday])
          raise
        end

        # ---------------------------------------------------------------- 足し引き

        def add_days(date, n)
          C.date_of(C.ord_of(date) + n)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_DAYS, [date, n])
          raise
        end

        def add_weeks(date, n)
          C.date_of(C.ord_of(date) + 7 * n)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_WEEKS, [date, n])
          raise
        end

        def add_months(date, n, end_mode = 0)
          C.date_of(add_months_ord(C.ord_of(date), n, end_mode))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_MONTHS, [date, n, end_mode])
          raise
        end

        # 年を足す。2/29 だけ leap_mode（0: 2/28、1: 3/1）で扱う。
        def add_years(date, n, leap_mode = 0)
          raise C.invalid('leap_mode は 0 か 1 です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(leap_mode)

          y, m, d = C.from_ord(C.ord_of(date))
          y2 = y + n
          C.need_year(y2)
          return C.date_of(leap_mode.zero? ? C.to_ord(y2, 2, 28) : C.to_ord(y2, 3, 1)) if m == 2 && d == 29 && !C.leap?(y2)

          C.date_of(C.to_ord(y2, m, d))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_YEARS, [date, n, leap_mode])
          raise
        end

        def add_ymd(date, years, months, days, end_mode = 0)
          r = add_months_ord(C.ord_of(date), years * 12 + months, end_mode)
          C.date_of(r + days)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_YMD, [date, years, months, days, end_mode])
          raise
        end

        # ---------------------------------------------------------------- 差

        def diff_days(from_date, to_date)
          C.ord_of(to_date, 'to') - C.ord_of(from_date, 'from')
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_DAYS, [from_date, to_date])
          raise
        end

        def diff_weeks(from_date, to_date)
          tdiv(C.ord_of(to_date, 'to') - C.ord_of(from_date, 'from'), 7)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_WEEKS, [from_date, to_date])
          raise
        end

        # 満の月数（add_months(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。
        def diff_months(from_date, to_date)
          diff_months_ord(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_MONTHS, [from_date, to_date])
          raise
        end

        def diff_years(from_date, to_date)
          tdiv(diff_months_ord(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to')), 12)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_YEARS, [from_date, to_date])
          raise
        end

        # [年, 月, 日]（整数 3 つ）。to が from より前なら INVALID。
        def diff_ymd(from_date, to_date)
          a = C.ord_of(from_date, 'from')
          b = C.ord_of(to_date, 'to')
          raise C.invalid('終了日が開始日より前です', error_code: ErrorCodes::END_BEFORE_START) if b < a

          m = diff_months_ord(a, b)
          base = add_months_ord(a, m, 0)
          [m / 12, m % 12, b - base]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_YMD, [from_date, to_date])
          raise
        end

        # ---------------------------------------------------------------- 月・年

        def first_of_month(date)
          y, m, = C.from_ord(C.ord_of(date))
          C.date_of(C.to_ord(y, m, 1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FIRST_OF_MONTH, [date])
          raise
        end

        def end_of_month(date)
          y, m, = C.from_ord(C.ord_of(date))
          C.date_of(C.to_ord(y, m, C.dim(y, m)))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_END_OF_MONTH, [date])
          raise
        end

        def days_in_month(year, month)
          C.need_month(month)
          C.need_year(year)
          C.dim(year, month)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DAYS_IN_MONTH, [year, month])
          raise
        end

        def leap_year?(year)
          C.need_year(year)
          C.leap?(year)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_IS_LEAP_YEAR, [year])
          raise
        end

        def day_of_year(date)
          n = C.ord_of(date)
          y, = C.from_ord(n)
          n - C.to_ord(y, 1, 1) + 1
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DAY_OF_YEAR, [date])
          raise
        end

        def add_year_month(ym, n)
          y, m = C.parse_ym(ym)
          y2, m2 = C.ym_add(y, m, n)
          C.fmt_ym(y2, m2)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ADD_YEAR_MONTH, [ym, n])
          raise
        end

        def diff_year_month(from_ym, to_ym)
          fy, fm = C.parse_ym(from_ym)
          ty, tm = C.parse_ym(to_ym)
          (ty * 12 + tm) - (fy * 12 + fm)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_DIFF_YEAR_MONTH, [from_ym, to_ym])
          raise
        end

        # 両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。
        def list_year_months(from_ym, to_ym)
          fy, fm = C.parse_ym(from_ym)
          ty, tm = C.parse_ym(to_ym)
          cnt = (ty * 12 + tm) - (fy * 12 + fm) + 1
          return [] if cnt <= 0
          raise C.range_error('一覧が 3,700 個を超えます', error_code: ErrorCodes::LIST_TOO_LONG) if cnt > C::LIST_LIMIT

          (0...cnt).map { |i| C.fmt_ym(*C.ym_add(fy, fm, i)) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_LIST_YEAR_MONTHS, [from_ym, to_ym])
          raise
        end

        # ---------------------------------------------------------------- 週

        def week_start(date, start = 0)
          n = C.ord_of(date)
          C.date_of(n - week_offset(n, start))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_WEEK_START, [date, start])
          raise
        end

        def week_end(date, start = 0)
          n = C.ord_of(date)
          C.date_of(n - week_offset(n, start) + 6)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_WEEK_END, [date, start])
          raise
        end

        def iso_week(date)
          n = C.ord_of(date)
          th = n - C.iso_wd(n) + 4 # その週の木曜日
          y, = C.from_ord(th)
          (th - C.to_ord(y, 1, 1)) / 7 + 1
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ISO_WEEK, [date])
          raise
        end

        def iso_week_year(date)
          n = C.ord_of(date)
          C.from_ord(n - C.iso_wd(n) + 4)[0]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ISO_WEEK_YEAR, [date])
          raise
        end

        # 1 日を含む週を第 1 週として、何週目か。
        def week_of_month(date, start = 0)
          y, m, d = C.from_ord(C.ord_of(date))
          off = week_offset(C.to_ord(y, m, 1), start)
          (off + d - 1) / 7 + 1
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_WEEK_OF_MONTH, [date, start])
          raise
        end

        # ---------------------------------------------------------------- 年度・期

        # 年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。
        def fiscal_year(date, start_month = 4)
          need_start(start_month)
          y, m, = C.from_ord(C.ord_of(date))
          m >= start_month ? y : y - 1
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FISCAL_YEAR, [date, start_month])
          raise
        end

        def fiscal_year_start(fiscal_year, start_month = 4)
          need_start(start_month)
          C.need_year(fiscal_year)
          C.date_of(C.to_ord(fiscal_year, start_month, 1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FISCAL_YEAR_START, [fiscal_year, start_month])
          raise
        end

        def fiscal_year_end(fiscal_year, start_month = 4)
          need_start(start_month)
          C.need_year(fiscal_year)
          return C.date_of(C.to_ord(fiscal_year, 12, 31)) if start_month == 1

          C.need_year(fiscal_year + 1)
          C.date_of(C.to_ord(fiscal_year + 1, start_month, 1) - 1)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FISCAL_YEAR_END, [fiscal_year, start_month])
          raise
        end

        def fiscal_quarter(date, start_month = 4)
          need_start(start_month)
          fiscal_k(C.ord_of(date), start_month)[2] / 3 + 1
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FISCAL_QUARTER, [date, start_month])
          raise
        end

        def quarter_start(date, start_month = 4)
          need_start(start_month)
          y, m, k = fiscal_k(C.ord_of(date), start_month)
          y2, m2 = C.ym_add(y, m, -(k % 3))
          C.date_of(C.to_ord(y2, m2, 1))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_QUARTER_START, [date, start_month])
          raise
        end

        def quarter_end(date, start_month = 4)
          need_start(start_month)
          y, m, k = fiscal_k(C.ord_of(date), start_month)
          y2, m2 = C.ym_add(y, m, 3 - (k % 3)) # 次の四半期の最初の月
          C.date_of(C.to_ord(y2, m2, 1) - 1)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_QUARTER_END, [date, start_month])
          raise
        end

        # 1 上期・2 下期。
        def fiscal_half(date, start_month = 4)
          need_start(start_month)
          fiscal_k(C.ord_of(date), start_month)[2] < 6 ? 1 : 2
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_FISCAL_HALF, [date, start_month])
          raise
        end

        # ---------------------------------------------------------------- 期間

        def overlaps?(a_from, a_to, b_from, b_to)
          af, at, bf, bt = [a_from, a_to, b_from, b_to].map { |x| C.ord_of(x) }
          raise C.invalid('期間の始めが終わりより後です', error_code: ErrorCodes::PERIOD_REVERSED) if af > at || bf > bt

          [af, bf].max <= [at, bt].min
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_OVERLAPS, [a_from, a_to, b_from, b_to])
          raise
        end

        def overlap_days(a_from, a_to, b_from, b_to)
          af, at, bf, bt = [a_from, a_to, b_from, b_to].map { |x| C.ord_of(x) }
          raise C.invalid('期間の始めが終わりより後です', error_code: ErrorCodes::PERIOD_REVERSED) if af > at || bf > bt

          [0, [at, bt].min - [af, bf].max + 1].max
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_OVERLAP_DAYS, [a_from, a_to, b_from, b_to])
          raise
        end

        # 期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。
        def list_days(from_date, to_date, weekdays = 127)
          f = C.ord_of(from_date, 'from')
          t = C.ord_of(to_date, 'to')
          raise C.invalid('weekdays は 1〜127 です', error_code: ErrorCodes::BAD_WEEKDAY_MASK) if weekdays < 1 || weekdays > 127

          out = []
          (f..t).each do |n|
            next if (weekdays & (1 << (C.iso_wd(n) - 1))).zero?

            out << C.date_of(n)
            raise C.range_error('一覧が 3,700 個を超えます', error_code: ErrorCodes::LIST_TOO_LONG) if out.length > C::LIST_LIMIT
          end
          out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_LIST_DAYS, [from_date, to_date, weekdays])
          raise
        end

        # YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。
        def valid_date?(text)
          return false unless text.is_a?(String)

          C.parse_iso(text)
          true
        rescue DateError
          false
        end

        # ---------------------------------------------------------------- 暦の周辺

        # 元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。
        def era_of(date)
          C.era_of_ord(C.ord_of(date))[0]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_ERA_OF, [date])
          raise
        end

        # 元号の年（元年は 1）。
        def era_year(date)
          C.era_parts(C.ord_of(date))[1]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_ERA_YEAR, [date])
          raise
        end

        # 元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字）。
        def eras
          C::ERAS.map { |e| [e[0], e[1], C.fmt_date(e[3]), e[4].nil? ? '' : C.fmt_date(e[4])] }
        end

        # 元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。
        def to_seireki(era, year)
          e = era.is_a?(String) ? era_by_name(era) : nil
          raise C.invalid('元号か年が不正です', error_code: ErrorCodes::BAD_ERA_NAME_OR_YEAR) if e.nil? || year < 1

          gy = C.from_ord(e[3])[0] + year - 1
          raise C.invalid('その元号にない年です', error_code: ErrorCodes::NO_SUCH_ERA_YEAR) if !e[4].nil? && gy > C.from_ord(e[4])[0]
          raise C.range_error('和暦は 1873〜2099 年だけです', error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if gy < C::WAREKI_MIN_YEAR || gy > C::WAREKI_MAX_YEAR

          gy
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_TO_SEIREKI, [era, year])
          raise
        end

        # 元号の切り替わりのルール
        ERA_RULE_LAW = 0 # 法律どおり、改元の日に切り替える
        ERA_RULE_FISCAL = 1 # 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま

        # 元号の番号つきの年 GYY（例 "504" = 令和 4 年）から西暦の年。
        # 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
        # （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
        # 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
        def year_from_code(text, rule = 0)
          g, yy = split_code(text, 3)
          code_year(g, yy, need_rule(rule))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_YEAR_FROM_CODE, [text, rule])
          raise
        end

        # 元号の番号つきの日付 GYYMMDD（例 "5040401" = 令和 4 年 4 月 1 日）を日付にする。
        # 年までは year_from_code と同じ決まり。存在しない日や、そのルールでその元号にならない日
        # （rule 0 の "4310501" = 平成 31 年 5 月 1 日 など）は INVALID。
        def from_code(text, rule = 0)
          g, yy = split_code(text, 7)
          r = need_rule(rule)
          gy = code_year(g, yy, r)
          m = text[3, 2].to_i
          d = text[5, 2].to_i
          raise C.invalid('存在しない日です', error_code: ComErrorCodes::NO_SUCH_DATE) if m < 1 || m > 12 || d < 1 || d > C.dim(gy, m)

          n = C.to_ord(gy, m, d)
          raise C.invalid('その元号の期間にない日です', error_code: HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if era_index(n, r) != g

          C.date_of(n)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_FROM_CODE, [text, rule])
          raise
        end

        # 日付を元号の番号つきの 7 けた GYYMMDD にする（例 2022-04-01 → "5040401"）。
        # 1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
        def to_code(date, rule = 0)
          n = C.ord_of(date)
          C.era_of_ord(n) # 1873〜2099 年の外は RANGE（rule より先）
          r = need_rule(rule)
          g, yy = era_index_year(n, r)
          _, m, d = C.from_ord(n)
          format('%d%02d%02d%02d', g, yy, m, d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_TO_CODE, [date, rule])
          raise
        end

        # 元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
        # 決まりは from_code と同じ。
        def code_to_ymd(text, rule = 0)
          y, m, d = C.from_ord(C.ord_of(from_code(text, rule)))
          format('%04d%02d%02d', y, m, d)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_CODE_TO_YMD, [text, rule])
          raise
        end

        # 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
        # 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
        def ymd_to_code(text, rule = 0)
          raise C.parse_error('半角数字 8 けたで書いてください', error_code: ErrorCodes::CODE_DIGITS) unless text.is_a?(String) && text.length == 8 && C.isdig(text)

          y = text[0, 4].to_i
          m = text[4, 2].to_i
          d = text[6, 2].to_i
          raise C.invalid('存在しない日です', error_code: ComErrorCodes::NO_SUCH_DATE) if y < 1 || m < 1 || m > 12 || d < 1 || d > C.dim(y, m)

          to_code(C.date_of(C.to_ord(y, m, d)), rule)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_YMD_TO_CODE, [text, rule])
          raise
        end

        # 元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
        # （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
        # 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。style・rule の範囲外は INVALID。
        def format_with_rule(date, style, rule)
          n = C.ord_of(date)
          C.era_of_ord(n) # 1873〜2099 年の外は RANGE（style・rule より先）
          raise C.invalid('style は 0〜3 です', error_code: ComErrorCodes::BAD_ENUM) unless style.is_a?(Integer) && style.between?(0, 3)

          r = need_rule(rule)
          g, ey = era_index_year(n, r)
          _, m, d = C.from_ord(n)
          kanji = C::ERAS[g - 1][0]
          letter = C::ERAS[g - 1][1]
          case style
          when 0 then "#{kanji}#{ey == 1 ? '元' : ey}年#{m}月#{d}日"
          when 1 then "#{kanji}#{ey}年#{m}月#{d}日"
          when 2 then "#{letter}#{ey}.#{m}.#{d}"
          else format('%s%02d.%02d.%02d', letter, ey, m, d)
          end
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_FORMAT_WITH_RULE, [date, style, rule])
          raise
        end

        # 年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）。
        def eto_of_year(year)
          C.need_year(year)
          i = (year - 4) % 60 # 4 年が甲子
          STEMS[i % 10] + BRANCHES[i % 12]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ETO_OF_YEAR, [year])
          raise
        end

        # 日の干支（60 日の周期。2000-01-01 は戊午）。
        def eto_of_day(date)
          n = C.ord_of(date)
          i = (n + C::JDN_OFFSET + 49) % 60 # 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
          STEMS[i % 10] + BRANCHES[i % 12]
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CALC_ETO_OF_DAY, [date])
          raise
        end

        # 基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。
        def school_grade(birth, on)
          b = C.ord_of(birth, 'birth')
          o = C.ord_of(on, 'on')
          raise C.invalid('基準日が生年月日より前です', error_code: HikariKit::Dates::ErrorCodes::BASE_BEFORE_BIRTH) if o < b

          by, bm, bd = C.from_ord(b)
          oy, om, = C.from_ord(o)
          school_year = om >= 4 ? oy : oy - 1
          entry = ([bm, bd] <=> [4, 1]) <= 0 ? by + 6 : by + 7
          g = school_year - entry + 1
          return 0 if g < 1

          g > 12 ? 13 : g
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AGES_SCHOOL_GRADE, [birth, on])
          raise
        end

        private

        # 半角数字 width けたを確かめ、[元号の番号, 年] を返す。
        def split_code(text, width)
          raise C.parse_error("半角数字 #{width} けたで書いてください", error_code: ErrorCodes::CODE_DIGITS) unless text.is_a?(String) && text.length == width && C.isdig(text)

          g = text[0].to_i
          yy = text[1, 2].to_i
          raise C.invalid('元号の番号（1〜5）か年が不正です', error_code: ErrorCodes::BAD_ERA_NUMBER_OR_YEAR) if g < 1 || g > 5 || yy < 1

          [g, yy]
        end

        def need_rule(rule)
          raise C.invalid('rule は 0（法律どおり）か 1（年度で切り替え）です', error_code: ComErrorCodes::BAD_ENUM) unless rule.is_a?(Integer) && [0, 1].include?(rule)

          rule
        end

        # 改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。
        def fiscal_first_year(start)
          y, m, d = C.from_ord(start)
          ([m, d] <=> [4, 1]) <= 0 ? y : y + 1
        end

        # 元号 g の、ルールでの [最初の年, 最後の年 or nil]。
        def era_years(g, rule)
          e = C::ERAS[g - 1]
          return [C.from_ord(e[3])[0], e[4].nil? ? nil : C.from_ord(e[4])[0]] if rule.zero?

          [fiscal_first_year(e[3]), g == C::ERAS.length ? nil : fiscal_first_year(C::ERAS[g][3])]
        end

        def code_year(g, yy, rule)
          first, last = era_years(g, rule)
          gy = C.from_ord(C::ERAS[g - 1][3])[0] + yy - 1
          raise C.invalid('その元号にない年です', error_code: ErrorCodes::NO_SUCH_ERA_YEAR) if gy < first || (!last.nil? && gy > last)
          raise C.range_error('和暦は 1873〜2099 年だけです', error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if gy < C::WAREKI_MIN_YEAR || gy > C::WAREKI_MAX_YEAR

          gy
        end

        # 通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。
        def era_index(n, rule)
          C.era_of_ord(n) # 範囲の確かめ
          if rule == 1
            y, m, = C.from_ord(n)
            n = C.to_ord(m >= 4 ? y : y - 1, 4, 1) # 年度の初日
          end
          g = 1
          C::ERAS.each_with_index { |e, k| g = k + 1 if n >= e[3] }
          g
        end

        def era_index_year(n, rule)
          g = era_index(n, rule)
          [g, C.from_ord(n)[0] - C.from_ord(C::ERAS[g - 1][3])[0] + 1]
        end

        # 0 の方へ切り捨てる整数の割り算
        def tdiv(a, b)
          q = a.abs / b.abs
          (a >= 0) == b.positive? ? q : -q
        end

        def add_months_ord(n, k, mode)
          raise C.invalid('月末の扱いは 0・1・2 です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)

          y, m, d = C.from_ord(n)
          y2, m2 = C.ym_add(y, m, k)
          dm = C.dim(y2, m2)
          return C.to_ord(y2, m2, dm) + (d - dm) if mode == 1 && d > dm # あふれた日数を翌月へ

          return C.to_ord(y2, m2, dm) if mode == 2 && d == C.dim(y, m)

          C.to_ord(y2, m2, [d, dm].min)
        end

        def diff_months_ord(a, b)
          return -diff_months_ord(b, a) if b < a

          fy, fm, = C.from_ord(a)
          ty, tm, = C.from_ord(b)
          m0 = (ty * 12 + tm) - (fy * 12 + fm)
          add_months_ord(a, m0, 0) <= b ? m0 : m0 - 1
        end

        # 週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）
        def week_offset(n, start)
          return C.iso_wd(n) - 1 if start == 0
          return C.iso_wd(n) % 7 if start == 1

          raise C.invalid('週の始まりは 0（月曜）か 1（日曜）です', error_code: ComErrorCodes::BAD_ENUM)
        end

        def need_start(sm)
          raise C.invalid('年度の始まりの月は 1〜12 です', error_code: ErrorCodes::BAD_FISCAL_START_MONTH) if sm < 1 || sm > 12
        end

        # [年, 月, 年度の最初の月から何か月目か（0〜11）]
        def fiscal_k(n, sm)
          y, m, = C.from_ord(n)
          [y, m, (m - sm) % 12]
        end

        def era_by_name(tok)
          C::ERAS.each do |e|
            return e if tok == e[0] || tok == e[2]
            return e if tok.length == 1 && tok.match?(/\A[A-Za-z]\z/) && tok.upcase == e[1]
          end
          nil
        end
      end
    end
  end
end
