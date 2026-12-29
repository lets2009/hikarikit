# frozen_string_literal: true

require 'date'

module HikariKit
  module Dates
    # 日本の祝日・休日。
    #
    # 対応範囲 1955-01-01〜2099-12-31。1955 年から内閣府の公表済みの年までは
    # 内閣府「国民の祝日」CSV と全日照合済み。それより先は現行法と春分・秋分の近似式による予測。
    #
    # 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。
    module Holidays
      MIN_YEAR = 1955
      MAX_YEAR = 2099

      FURIKAE_START = Date.new(1973, 4, 12, Date::GREGORIAN)
      KOKUMIN_START = Date.new(1985, 12, 27, Date::GREGORIAN)
      LAW_2007 = Date.new(2007, 1, 1, Date::GREGORIAN)

      module_function

      # 祝日・休日の名称。祝日でなければ nil。範囲外は DateError（:range）。
      def name_of(date)
        check_range(date)
        name = national(date)
        return name if name

        # 振替休日
        if date >= LAW_2007 + 1
          k = date - 1
          while national(k)
            return '休日' if k.sunday? && k >= LAW_2007

            k -= 1
          end
        end
        prev = date - 1
        return '休日' if prev >= FURIKAE_START && prev < LAW_2007 && prev.sunday? && national(prev)

        # 国民の休日
        if date >= KOKUMIN_START && national(prev) && national(date + 1)
          return '休日' if date >= LAW_2007 || !date.sunday?
        end
        nil
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HOLIDAYS_NAME_OF, [date])
        raise
      end

      # 祝日・休日なら true。範囲外は DateError（:range）。
      def holiday?(date)
        !name_of(date).nil?
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_HOLIDAYS_IS_HOLIDAY, [date])
        raise
      end

      def check_range(date)
        return unless date.year < MIN_YEAR || date.year > MAX_YEAR

        raise DateError.new(:range, "祝日は #{MIN_YEAR}〜#{MAX_YEAR} 年だけ扱えます", error_code: ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE)
      end

      # その月の第 n 月曜日の日
      def nth_monday(y, m, n)
        first = Date.new(y, m, 1, Date::GREGORIAN)
        1 + (1 - first.wday) % 7 + 7 * (n - 1)
      end

      # 0 方向への切り捨ての除算（Java の整数除算と同じ）
      def trunc_div(a, b)
        q = a.abs / b.abs
        (a < 0) == (b < 0) ? q : -q
      end

      # 春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）。整数（100 万倍）で計算する。
      def vernal_equinox(y)
        if y <= 1979
          (20_835_700 + 242_194 * (y - 1980) - 1_000_000 * trunc_div(y - 1983, 4)) / 1_000_000
        else
          (20_843_100 + 242_194 * (y - 1980) - 1_000_000 * trunc_div(y - 1980, 4)) / 1_000_000
        end
      end

      # 秋分日
      def autumnal_equinox(y)
        if y <= 1979
          (23_258_800 + 242_194 * (y - 1980) - 1_000_000 * trunc_div(y - 1983, 4)) / 1_000_000
        else
          (23_248_800 + 242_194 * (y - 1980) - 1_000_000 * trunc_div(y - 1980, 4)) / 1_000_000
        end
      end

      # 国民の祝日（振替休日・国民の休日を除く）。範囲外の年は nil。
      def national(date)
        y = date.year
        return nil if y < MIN_YEAR || y > MAX_YEAR

        d = date.day
        case date.month
        when 1
          return '元日' if d == 1
          return '成人の日' if y <= 1999 ? d == 15 : d == nth_monday(y, 1, 2)
        when 2
          return '建国記念の日' if d == 11 && y >= 1967
          return '天皇誕生日' if d == 23 && y >= 2020
          return '大喪の礼' if y == 1989 && d == 24
        when 3
          return '春分の日' if d == vernal_equinox(y)
        when 4
          return (y <= 1988 ? '天皇誕生日' : (y <= 2006 ? 'みどりの日' : '昭和の日')) if d == 29
          return '結婚の儀' if y == 1959 && d == 10
        when 5
          return '憲法記念日' if d == 3
          return 'みどりの日' if d == 4 && y >= 2007
          return 'こどもの日' if d == 5
          return '休日（祝日扱い）' if y == 2019 && d == 1
        when 6
          return '結婚の儀' if y == 1993 && d == 9
        when 7
          return (d == 23 ? '海の日' : (d == 24 ? 'スポーツの日' : nil)) if y == 2020
          return (d == 22 ? '海の日' : (d == 23 ? 'スポーツの日' : nil)) if y == 2021
          return '海の日' if y >= 1996 && y <= 2002 && d == 20
          return '海の日' if y >= 2003 && d == nth_monday(y, 7, 3)
        when 8
          return (d == 10 ? '山の日' : nil) if y == 2020
          return (d == 8 ? '山の日' : nil) if y == 2021
          return '山の日' if y >= 2016 && d == 11
        when 9
          return '秋分の日' if d == autumnal_equinox(y)
          return '敬老の日' if y >= 1966 && y <= 2002 && d == 15
          return '敬老の日' if y >= 2003 && d == nth_monday(y, 9, 3)
        when 10
          return nil if y == 2020 || y == 2021 # 五輪の年は 7 月へ移動

          return '体育の日' if y >= 1966 && y <= 1999 && d == 10
          if y >= 2000 && d == nth_monday(y, 10, 2)
            return y <= 2018 ? '体育の日' : (y == 2019 ? '体育の日（スポーツの日）' : 'スポーツの日')
          end
          return '休日（祝日扱い）' if y == 2019 && d == 22
        when 11
          return '文化の日' if d == 3
          return '勤労感謝の日' if d == 23
          return '即位礼正殿の儀' if y == 1990 && d == 12
        else # 12 月（月は 1〜12 のどれか）
          return '天皇誕生日' if d == 23 && y >= 1989 && y <= 2018
        end
        nil
      end
    end
  end
end
