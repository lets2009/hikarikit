# frozen_string_literal: true

module HikariKit
  module DatesTerms
    # 締め・支払い・契約の内部の部品。日付は 0001-01-01 を 1 とする通日（整数）で計算する。
    module Util
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      E = HikariKit::DatesCalendar::Engine

      LIST_LIMIT = 3700
      MONTH_LIMIT = 1200
      RENEW_LIMIT = 10_000
      TERM_MONTHS_MAX = 12_000
      TERM_DAYS_MAX = 3_660_000
      SITE_DAYS_MAX = 3650
      SITE_MONTHS_MAX = 120
      WS = " \t\r\n"

      module_function

      # 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形
      def squash(text)
        B.fullwidth_ascii_to_half(text).delete(WS)
      end

      def digit?(c)
        !c.nil? && c >= '0' && c <= '9'
      end

      # s の i から ASCII の数字を読む → [値, 次の位置]。数字が無い・maxlen 桁を超えるときは !PARSE
      def digits_at(s, i, maxlen)
        j = i
        j += 1 while j < s.length && digit?(s[j])
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if j == i || j - i > maxlen

        [s[i...j].to_i, j]
      end

      # y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日
      def close_of(y, m, c)
        dm = C.dim(y, m)
        C.to_ord(y, m, c.zero? || c >= dm ? dm : c)
      end

      # n 日を含む締めの期間の締め日（通日）
      def closing_ord(n, c)
        y, m, = C.from_ord(n)
        e = close_of(y, m, c)
        return e if n <= e

        y2, m2 = C.ym_add(y, m, 1)
        close_of(y2, m2, c)
      end

      # 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）
      def need_enum(value, allowed)
        raise B.invalid(nil, '番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless allowed.include?(value)
      end

      def parse_calendar(text)
        E.parse_calendar(text)
      end

      def bd?(cal, n)
        E.bd?(cal, n)
      end

      # 休みの日の寄せ方。0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）
      def adjust_day(cal, n, mode)
        return n if mode.zero? || E.bd?(cal, n)
        return E.step(cal, n, 1) if mode == 1
        return E.step(cal, n, -1) if mode == 2

        ym = C.from_ord(n)[0, 2]
        if mode == 3
          f = E.step(cal, n, 1)
          return C.from_ord(f)[0, 2] == ym ? f : E.step(cal, n, -1)
        end
        p = E.step(cal, n, -1)
        C.from_ord(p)[0, 2] == ym ? p : E.step(cal, n, 1)
      end

      def add_months_ord(n, k, mode)
        HikariKit::DatesCalc::DateCalc.send(:add_months_ord, n, k, mode)
      end
    end
  end
end
