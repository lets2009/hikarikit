# frozen_string_literal: true

require 'date'
require 'set'

module HikariKit
  module Dates
    # 営業日のカレンダー。変更できない（作り直して使う）。
    #
    #   cal = HikariKit::Dates::BusinessCalendar::STANDARD            # 土日祝休み
    #   company = HikariKit::Dates::BusinessCalendar::GOVERNMENT      # ＋年末年始
    #               .with_closed_days([Date.new(2026, 8, 13)])      # ＋会社の休み
    #   d = cal.add_business_days(Date.new(2026, 12, 25), 3)
    class BusinessCalendar
      # 土曜
      OFF_SAT = 0x01
      # 日曜
      OFF_SUN = 0x02
      # 祝日・休日
      OFF_HOLIDAY = 0x04
      # 12/29〜1/3（官公庁・多くの会社）
      OFF_YEAREND = 0x08
      # 12/31〜1/3（銀行）
      OFF_BANK = 0x10

      # 休みが続きすぎる設定で止まらないための上限
      MAX_CONSECUTIVE_OFF = 366

      # OR で組み合わせた OFF_* の値
      attr_reader :flags

      # OFF_* の組み合わせから作る。
      def self.of(flags)
        new(flags, Set.new)
      end

      def initialize(flags, closed_days)
        @flags = flags
        @closed_days = closed_days.freeze
        freeze
      end

      # 土日祝休み
      STANDARD = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY)
      # 土日祝と 12/29〜1/3 が休み
      GOVERNMENT = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_YEAREND)
      # 土日祝と 12/31〜1/3 が休み（銀行）
      BANK = of(OFF_SAT | OFF_SUN | OFF_HOLIDAY | OFF_BANK)

      # 会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す。
      def with_closed_days(days)
        s = @closed_days.dup
        days.each { |d| s << d }
        BusinessCalendar.new(@flags, s)
      end

      # 営業日なら true。祝日を見る設定で範囲外の年は DateError（:range）。
      def business_day?(date)
        m = date.month
        d = date.day
        return false if (@flags & OFF_SAT) != 0 && date.saturday?
        return false if (@flags & OFF_SUN) != 0 && date.sunday?
        return false if (@flags & OFF_YEAREND) != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))
        return false if (@flags & OFF_BANK) != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3))
        return false if (@flags & OFF_HOLIDAY) != 0 && Holidays.holiday?(date)

        !@closed_days.include?(date)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY, [date])
        raise
      end

      # n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）。
      def add_business_days(date, n)
        s = n >= 0 ? 1 : -1
        d = date
        n.abs.times { d = step(d, s) }
        d
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS, [date, n])
        raise
      end

      # 休みの日を営業日に寄せる。営業日ならそのまま。mode は Adjust の値（番号でも可）。
      def adjust(date, mode)
        look_mode = mode
        mode = Adjust.of_code(mode) if mode.is_a?(Integer)
        raise DateError.new(:invalid, "寄せ方が不正です: #{mode.inspect}", error_code: ComErrorCodes::BAD_ENUM) unless Adjust::VALUES.include?(mode)
        return date if mode == Adjust::NONE || business_day?(date)

        case mode
        when Adjust::FOLLOWING
          step(date, 1)
        when Adjust::PRECEDING
          step(date, -1)
        when Adjust::MODIFIED_FOLLOWING
          f = step(date, 1)
          f.month == date.month ? f : step(date, -1)
        else # MODIFIED_PRECEDING
          p = step(date, -1)
          p.month == date.month ? p : step(date, 1)
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_ADJUST, [date, look_mode])
        raise
      end

      # from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）。
      def count_business_days(from, to)
        look_from = from
        look_to = to
        sign = 1
        if from > to
          from, to = to, from
          sign = -1
        end
        c = 0
        days = (to - from).to_i
        d = from
        (0..days).each do
          c += 1 if business_day?(d)
          d += 1
        end
        c * sign
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS, [look_from, look_to])
        raise
      end

      # 締め日・支払日の計算（例: 20日締め翌月10日払い）。
      #
      # date        取引日（納品日・請求日など）
      # closing_day 締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
      # months_after 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
      # pay_day     支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
      # mode        支払日が休みのときの寄せ方（Adjust）
      def payment_date(date, closing_day, months_after, pay_day, mode)
        if closing_day < 0 || (closing_day > 31 && closing_day != 99) || pay_day < 0 || (pay_day > 31 && pay_day != 99) || months_after < 0 || months_after > 120
          raise DateError.new(:invalid, '締め日・支払日の指定が不正です', error_code: ErrorCodes::BAD_PAYMENT_TERMS)
        end

        y = date.year
        m = date.month
        len = Wareki.send(:days_in_month, y, m)
        close = closing_day == 0 || closing_day > len ? len : closing_day
        total = y * 12 + (m - 1)
        total += 1 if date.day > close
        total += months_after
        y = total / 12
        m = total % 12 + 1
        raise DateError.new(:range, '日付が範囲外になりました', error_code: ErrorCodes::DATE_OUT_OF_RANGE) if y > 9999

        len = Wareki.send(:days_in_month, y, m)
        pd = pay_day == 0 || pay_day > len ? len : pay_day
        adjust(Date.new(y, m, pd, Date::GREGORIAN), mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_PAYMENT_DATE, [date, closing_day, months_after, pay_day, mode])
        raise
      end

      # その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
      # n=0 や、その月の営業日の数を超える n は DateError（:invalid）。
      def nth_business_day_of_month(year, month, n)
        raise DateError.new(:invalid, 'n または月が不正です', error_code: ErrorCodes::BAD_NTH_OR_MONTH) if n == 0 || month < 1 || month > 12

        raise DateError.new(:range, "年が範囲外です（1〜9999）", error_code: ErrorCodes::YEAR_OUT_OF_RANGE) if year < 1 || year > 9999

        len = Wareki.send(:days_in_month, year, month)
        count = 0
        target = n.abs
        (1..len).each do |i|
          d = Date.new(year, month, n > 0 ? i : len + 1 - i, Date::GREGORIAN)
          if business_day?(d)
            count += 1
            return d if count == target
          end
        end
        raise DateError.new(:invalid, "#{year}年#{month}月の営業日は #{count} 日しかありません", error_code: ErrorCodes::NOT_ENOUGH_BUSINESS_DAYS)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH, [year, month, n])
        raise
      end

      # その月の最初の営業日
      def first_business_day_of_month(year, month)
        nth_business_day_of_month(year, month, 1)
      end

      # その月の最後の営業日（月末の営業日）
      def last_business_day_of_month(year, month)
        nth_business_day_of_month(year, month, -1)
      end

      private

      def step(date, step)
        d = date
        MAX_CONSECUTIVE_OFF.times do
          d += step
          raise DateError.new(:range, '日付が範囲外になりました', error_code: ErrorCodes::DATE_OUT_OF_RANGE) if d.year < 1 || d.year > 9999
          return d if business_day?(d)
        end
        raise DateError.new(:invalid, '営業日が見つかりません（休みが続きすぎます）', error_code: ErrorCodes::NO_BUSINESS_DAY)
      end
    end
  end
end
