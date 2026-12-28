# frozen_string_literal: true

require 'date'
require_relative '../dates'

module HikariKit
  module DatesCalc
    # 日付モジュールと同じ例外（kind は :range / :invalid / :parse）
    DateError = HikariKit::Dates::DateError

    # 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の共通の部品。内部用。
    #
    # 日付は 0001-01-01 を 1 とする通日（整数）で計算する（先発グレゴリオ暦。浮動小数点・暦の癖には頼らない）。
    # 公開の関数は Date で受け渡し、境目（ord_of・date_of）だけで通日と変換する。
    module Core
      # 一覧の要素・営業日を探す日数の上限
      LIST_LIMIT = 3700
      # 祝日の範囲（年）
      HOL_MIN = 1955
      HOL_MAX = 2099
      # 和暦の範囲（年）
      WAREKI_MIN_YEAR = 1873
      WAREKI_MAX_YEAR = 2099

      MIN_ORD = 1
      # 9999-12-31
      MAX_ORD = 3_652_059
      # 通日 + JDN_OFFSET = ユリウス通日
      JDN_OFFSET = 1_721_425
      CUM = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334].freeze

      module_function

      # 日付が範囲外のときの番号（dates の DATE_OUT_OF_RANGE）。dates_calc に依存する分野が、dates を直接は参照しないで使えるようにする。
      DATE_OUT_OF_RANGE_CODE = HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE

      def range_error(message = '日付が範囲外です', error_code: DATE_OUT_OF_RANGE_CODE)
        DateError.new(:range, message, error_code: error_code)
      end

      def invalid(message = '不正な値です', error_code: nil)
        DateError.new(:invalid, message, error_code: error_code)
      end

      def parse_error(message = '読み取れません', error_code: nil)
        DateError.new(:parse, message, error_code: error_code)
      end

      def leap?(y)
        (y % 4).zero? && !(y % 100).zero? || (y % 400).zero?
      end

      def dim(y, m)
        return leap?(y) ? 29 : 28 if m == 2

        [4, 6, 9, 11].include?(m) ? 30 : 31
      end

      # 年月日 → 通日（0001-01-01 = 1）
      def to_ord(y, m, d)
        y1 = y - 1
        y1 * 365 + y1 / 4 - y1 / 100 + y1 / 400 + CUM[m - 1] + (m > 2 && leap?(y) ? 1 : 0) + d
      end

      # 通日 → [年, 月, 日]
      def from_ord(n)
        q400, r = (n - 1).divmod(146_097)
        q100 = [r / 36_524, 3].min
        r -= q100 * 36_524
        q4, r = r.divmod(1461)
        q1 = [r / 365, 3].min
        r -= q1 * 365
        y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1
        m = 1
        while r >= dim(y, m)
          r -= dim(y, m)
          m += 1
        end
        [y, m, r + 1]
      end

      # ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜
      def iso_wd(n)
        (n - 1) % 7 + 1
      end

      # 通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら RANGE）
      def chk(n)
        raise range_error if n < MIN_ORD || n > MAX_ORD

        n
      end

      # Date（DateTime は日付部分だけ）→ 通日。暦の設定（Date::ITALY など）には左右されない（ユリウス日から求める）
      def ord_of(value, name = 'date')
        raise invalid("#{name} は Date で指定してください") unless value.is_a?(Date)

        chk(value.jd - JDN_OFFSET)
      end

      # 通日 → Date（先発グレゴリオ暦。範囲外は RANGE）
      def date_of(n)
        chk(n)
        Date.jd(n + JDN_OFFSET, Date::GREGORIAN)
      end

      def fmt_date(n)
        y, m, d = from_ord(n)
        format('%04d-%02d-%02d', y, m, d)
      end

      # 半角の数字だけの空でない文字列か
      def isdig(s)
        !s.empty? && s.match?(/\A[0-9]+\z/)
      end

      # YYYY-MM-DD（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。
      def parse_iso(s)
        unless s.length == 10 && s[4] == '-' && s[7] == '-' && isdig(s[0, 4]) && isdig(s[5, 2]) && isdig(s[8, 2])
          raise invalid('YYYY-MM-DD の形ではありません', error_code: ErrorCodes::DATE_FORMAT)
        end

        y = s[0, 4].to_i
        m = s[5, 2].to_i
        d = s[8, 2].to_i
        raise invalid('存在しない日付です', error_code: ComErrorCodes::NO_SUCH_DATE) if y < 1 || m < 1 || m > 12 || d < 1 || d > dim(y, m)

        to_ord(y, m, d)
      end

      # YYYY-MM → [年, 月]。形の誤り・月が 1〜12 以外は INVALID、0000 年は RANGE。
      def parse_ym(s)
        raise invalid('YYYY-MM の形ではありません', error_code: ErrorCodes::YEAR_MONTH_FORMAT) unless s.is_a?(String) && s.length == 7 && s[4] == '-' &&
                                                          isdig(s[0, 4]) && isdig(s[5, 2])

        y = s[0, 4].to_i
        m = s[5, 2].to_i
        raise invalid('月は 1〜12 です', error_code: ErrorCodes::BAD_MONTH) if m < 1 || m > 12
        raise range_error if y < 1

        [y, m]
      end

      def fmt_ym(y, m)
        format('%04d-%02d', y, m)
      end

      # 年月に k か月を足す → [年, 月]
      def ym_add(y, m, k)
        t = y * 12 + (m - 1) + k
        y2 = t / 12
        m2 = t % 12 + 1
        raise range_error if y2 < 1 || y2 > 9999

        [y2, m2]
      end

      def need_year(y)
        raise range_error('年は 1〜9999 です', error_code: HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if y < 1 || y > 9999
      end

      def need_month(m)
        raise invalid('月は 1〜12 です', error_code: ErrorCodes::BAD_MONTH) if m < 1 || m > 12
      end

      # ---- 曜日の名前
      WD_KANJI = '月火水木金土日'
      WD_EN3 = %w[Mon Tue Wed Thu Fri Sat Sun].freeze
      WD_EN = %w[Monday Tuesday Wednesday Thursday Friday Saturday Sunday].freeze

      # ---- 元号（名前, 略記の英字, 1 文字, 初日, 末日 または nil）
      ERAS = [
        ['明治', 'M', '明', to_ord(1868, 1, 25), to_ord(1912, 7, 29)].freeze,
        ['大正', 'T', '大', to_ord(1912, 7, 30), to_ord(1926, 12, 24)].freeze,
        ['昭和', 'S', '昭', to_ord(1926, 12, 25), to_ord(1989, 1, 7)].freeze,
        ['平成', 'H', '平', to_ord(1989, 1, 8), to_ord(2019, 4, 30)].freeze,
        ['令和', 'R', '令', to_ord(2019, 5, 1), nil].freeze
      ].freeze
      WAREKI_MIN_ORD = to_ord(WAREKI_MIN_YEAR, 1, 1)
      WAREKI_MAX_ORD = to_ord(WAREKI_MAX_YEAR, 12, 31)

      # 通日の元号の行（1873-01-01〜2099-12-31 の外は RANGE）
      def era_of_ord(n)
        raise range_error('和暦は 1873-01-01〜2099-12-31 だけです', error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if n < WAREKI_MIN_ORD || n > WAREKI_MAX_ORD

        ERAS.reverse_each { |e| return e if n >= e[3] }
        raise '到達しない'
      end

      # [元号の行, 元号の年]
      def era_parts(n)
        e = era_of_ord(n)
        [e, from_ord(n)[0] - from_ord(e[3])[0] + 1]
      end

      # ---- 祝日（既存の日付モジュールの表。範囲外は RANGE）
      HOL_CACHE = {}

      # 祝日の名前。祝日でなければ nil。1955〜2099 年の外は RANGE。
      def holiday_name(n)
        return HOL_CACHE[n] if HOL_CACHE.key?(n)

        y, m, d = from_ord(n)
        raise range_error('祝日は 1955〜2099 年だけです', error_code: HikariKit::Dates::ErrorCodes::HOLIDAY_YEAR_OUT_OF_RANGE) if y < HOL_MIN || y > HOL_MAX

        HOL_CACHE.clear if HOL_CACHE.size > 20_000
        HOL_CACHE[n] = HikariKit::Dates::Holidays.name_of(Date.new(y, m, d, Date::GREGORIAN))
      end
    end
  end
end
