# frozen_string_literal: true

module HikariKit
  module DatesTerms
    # 日割り（関数 id dates.terms.prorate・dates.terms.prorate_business）。
    # 金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型
    module Prorate
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      U = Util
      AMOUNT_MAX = 10**12

      module_function

      def prorate_args(amount, a, b)
        raise B.invalid(nil, '金額が負です', error_code: ErrorCodes::NEGATIVE_AMOUNT) if amount.negative?
        raise B.range_error('金額は 10^12 までです', error_code: ErrorCodes::AMOUNT_TOO_LARGE) if amount > AMOUNT_MAX
        raise B.invalid(nil, '開始が終了より後です', error_code: HikariKit::DatesCalc::ErrorCodes::END_BEFORE_START) if a > b

        ya, ma, da = C.from_ord(a)
        yb, mb, db = C.from_ord(b)
        raise B.invalid(nil, '開始と終了は同じ月です', error_code: ErrorCodes::NOT_SAME_MONTH) if [ya, ma] != [yb, mb]

        [ya, ma, da, db]
      end

      # 月額 amount を from_date〜to_date の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）
      def prorate(amount, from_date, to_date, basis, mode)
        U.need_enum(basis, [0, 1])
        U.need_enum(mode, [0, 1, 2, 3])
        a = C.ord_of(from_date)
        b = C.ord_of(to_date)
        y, m, da, db = prorate_args(amount, a, b)
        dm = C.dim(y, m)
        return amount if da == 1 && db == dm

        days = b - a + 1
        return B.round_div(amount * days, dm, mode) if basis.zero?

        B.round_div(amount * [days, 30].min, 30, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_PRORATE, [amount, from_date, to_date, basis, mode])
        raise
      end

      # 月額 amount を営業日の数で日割りする
      def prorate_business(amount, from_date, to_date, calendar, mode)
        U.need_enum(mode, [0, 1, 2, 3])
        a = C.ord_of(from_date)
        b = C.ord_of(to_date)
        y, m, = prorate_args(amount, a, b)
        cal = U.parse_calendar(calendar)
        first = C.to_ord(y, m, 1)
        last = C.to_ord(y, m, C.dim(y, m))
        den = (first..last).count { |n| U.bd?(cal, n) }
        raise B.invalid(nil, 'その月に営業日がありません', error_code: ErrorCodes::NO_BUSINESS_DAY_IN_MONTH) if den.zero?

        num = (a..b).count { |n| U.bd?(cal, n) }
        B.round_div(amount * num, den, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_PRORATE_BUSINESS, [amount, from_date, to_date, calendar, mode])
        raise
      end
    end
  end
end
