# frozen_string_literal: true

module HikariKit
  module DatesTerms
    # 締めと支払いの書き方・締めの期間と月度・支払日・手形のサイト（関数 id dates.terms.parse ほか）。
    # 締め日 closing_day は 0〜31（0 と 31 は月末）。カレンダー calendar は dates_calendar の定義の文字列。
    # 休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）
    # 月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）
    module Terms
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      U = Util
      KA = 'かヶケカヵ箇'
      PAY_SUFFIX = ['お支払い', 'お支払', '支払い', '支払', '払い', '払', '振込み', '振込'].freeze

      # close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か
      TermSpec = Struct.new(:close, :after, :pay, :days) do
        def spec
          return "close=#{close};days=#{days}" unless days.nil?

          "close=#{close};after=#{after};pay=#{pay}"
        end

        def japanese
          c = close.zero? ? '月末' : "#{close}日"
          return "#{c}締め#{days}日後払い" unless days.nil?

          p = pay.zero? ? '末' : "#{pay}日"
          a = after <= 2 ? %w[当月 翌月 翌々月][after] : "#{after}か月後の"
          "#{c}締め#{a}#{p}払い"
        end
      end

      module_function

      def day31(v)
        v == 31 ? 0 : v
      end

      def spec_terms(text)
        spec = B.parse_spec(text, %w[close after pay days])
        close = B.spec_int(spec, 'close', 0, 31)
        if spec.key?('days')
          %w[after pay].each { |k| raise B.invalid(k, error_code: ErrorCodes::SPEC_KEY_NOT_ALLOWED) if spec.key?(k) }
          return TermSpec.new(day31(close), nil, nil, B.spec_int(spec, 'days', 1, U::SITE_DAYS_MAX))
        end
        after = B.spec_int(spec, 'after', 0, 120)
        pay = B.spec_int(spec, 'pay', 0, 31)
        TermSpec.new(day31(close), after, day31(pay), nil)
      end

      # 月末日・月末・末日・末・N日 を読む → [日（0 は月末）, 次の位置]。読めなければ nil
      def day_at(s, i)
        ['月末日', '月末', '末日', '末'].each do |w|
          return [0, i + w.length] if s[i, w.length] == w
        end
        if i < s.length && U.digit?(s[i])
          n, j = U.digits_at(s, i, 3)
          if j < s.length && s[j] == '日'
            raise B.invalid(nil, '日は 1〜31 です', error_code: ErrorCodes::BAD_CLOSING_DAY) if n < 1 || n > 31

            return [day31(n), j + 1]
          end
        end
        nil
      end

      def starts?(s, w, i)
        s[i, w.length] == w
      end

      def phrase_pay(s, i, close, after)
        got = day_at(s, i)
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if got.nil?

        pay, j = got
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless [''].concat(PAY_SUFFIX).include?(s[j..])

        TermSpec.new(close, after, pay, nil)
      end

      def phrase_terms(text)
        s = U.squash(text).gsub('〆', '締め')
        s = s[2..] if s.start_with?('毎月')
        got = day_at(s, 0)
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if got.nil?

        close, i = got
        if starts?(s, '締め', i)
          i += 2
        elsif starts?(s, '締', i)
          i += 1
        else
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
        end
        if i < s.length && U.digit?(s[i])
          n, j = U.digits_at(s, i, 4)
          if j < s.length && s[j] == '日' && (starts?(s, '後', j + 1) || starts?(s, 'サイト', j + 1))
            raise B.invalid(nil, '日数は 1〜3650 です', error_code: ErrorCodes::BAD_TERM_LENGTH) if n < 1 || n > U::SITE_DAYS_MAX

            j = starts?(s, '後', j + 1) ? j + 2 : j + 4
            raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless [''].concat(PAY_SUFFIX).include?(s[j..])

            return TermSpec.new(close, nil, nil, n)
          end
          if j < s.length && KA.include?(s[j]) && starts?(s, '月後', j + 1)
            raise B.invalid(nil, '月数は 1〜120 です', error_code: ErrorCodes::BAD_TERM_LENGTH) if n < 1 || n > 120

            after = n
            i = j + 3
            i += 1 if starts?(s, 'の', i)
            return phrase_pay(s, i, close, after)
          end
        end
        [['翌々月', 2], ['翌翌月', 2], ['翌月', 1], ['当月', 0]].each do |w, a|
          return phrase_pay(s, i + w.length, close, a) if starts?(s, w, i)
        end
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
      end

      # 締めと支払いの書き方（日本語か close=…;after=…;pay=… の spec）を読む
      def read_terms(text)
        text.include?('=') ? spec_terms(text) : phrase_terms(text)
      end

      def need_close(c)
        raise B.invalid(nil, '締め日は 0〜31 です（0 と 31 は月末）', error_code: ErrorCodes::BAD_CLOSING_DAY) if c.negative? || c > 31
      end

      # y 年 m 月の締めの期間の初日（前の月の締め日の翌日）
      def prev_close_next_day(y, m, c)
        if y == 1 && m == 1
          return 1 if c.zero? || c >= 31

          raise B.range_error('0001-01 より前の締め日は扱えません', error_code: HikariKit::Dates::ErrorCodes::DATE_OUT_OF_RANGE)
        end
        py, pm = C.ym_add(y, m, -1)
        U.close_of(py, pm, c) + 1
      end

      def pay_ord(n, t)
        e = U.closing_ord(n, t.close)
        return C.chk(e + t.days) unless t.days.nil?

        y, m, = C.from_ord(e)
        y2, m2 = C.ym_add(y, m, t.after)
        U.close_of(y2, m2, t.pay)
      end

      def need_naming_enum(naming)
        U.need_enum(naming, [0, 1])
      end

      # 期間の始まりの月で名づけるのは締め日 0〜28 だけ
      def need_naming(c, naming)
        raise B.invalid(nil, '期間の始まりの月で名づけるのは締め日 0〜28 だけです', error_code: ErrorCodes::NAMING_CLOSING_DAY) if naming == 1 && c > 28
      end

      def count_months(ya, ma, yb, mb)
        cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1
        raise B.range_error('月の一覧は 1200 か月までです', error_code: ErrorCodes::TOO_MANY_MONTHS) if cnt > U::MONTH_LIMIT

        cnt
      end

      # 締めと支払いの書き方を spec（close=20;after=1;pay=10）にする
      def parse(text)
        read_terms(text).spec
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_PARSE, [text])
        raise
      end

      # 書き方か spec を日本語の書き方（20日締め翌月10日払い）にする
      def format(text)
        read_terms(text).japanese
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_FORMAT, [text])
        raise
      end

      # date を含む締めの期間の締め日
      def closing_date(date, closing_day)
        need_close(closing_day)
        C.date_of(U.closing_ord(C.ord_of(date), closing_day))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_CLOSING_DATE, [date, closing_day])
        raise
      end

      # date を含む締めの期間 [初日, 締め日]
      def closing_period(date, closing_day)
        need_close(closing_day)
        e = U.closing_ord(C.ord_of(date), closing_day)
        y, m, = C.from_ord(e)
        [C.date_of(prev_close_next_day(y, m, closing_day)), C.date_of(e)]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_CLOSING_PERIOD, [date, closing_day])
        raise
      end

      # 年月 from_ym〜to_ym（YYYY-MM）の月ごとの締め日の一覧。1,200 か月まで
      def closing_dates(from_ym, to_ym, closing_day)
        ya, ma = C.parse_ym(from_ym)
        yb, mb = C.parse_ym(to_ym)
        need_close(closing_day)
        cnt = count_months(ya, ma, yb, mb)
        (0...[cnt, 0].max).map do |k|
          y, m = C.ym_add(ya, ma, k)
          C.date_of(U.close_of(y, m, closing_day))
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_CLOSING_DATES, [from_ym, to_ym, closing_day])
        raise
      end

      # date の月度（YYYY-MM）
      def fiscal_month(date, closing_day, naming)
        need_naming_enum(naming)
        need_close(closing_day)
        need_naming(closing_day, naming)
        y, m, = C.from_ord(U.closing_ord(C.ord_of(date), closing_day))
        y, m = C.ym_add(y, m, -1) if naming == 1 && closing_day != 0
        C.fmt_ym(y, m)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_FISCAL_MONTH, [date, closing_day, naming])
        raise
      end

      # 月度 ym（YYYY-MM）の期間 [初日, 末日]
      def fiscal_month_range(ym, closing_day, naming)
        need_naming_enum(naming)
        y, m = C.parse_ym(ym)
        need_close(closing_day)
        need_naming(closing_day, naming)
        if naming == 1 && closing_day != 0
          y2, m2 = C.ym_add(y, m, 1)
          return [C.date_of(U.close_of(y, m, closing_day) + 1), C.date_of(U.close_of(y2, m2, closing_day))]
        end
        [C.date_of(prev_close_next_day(y, m, closing_day)), C.date_of(U.close_of(y, m, closing_day))]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_FISCAL_MONTH_RANGE, [ym, closing_day, naming])
        raise
      end

      # 取引日 date の支払日
      def payment_date(date, terms, calendar, adjust)
        U.need_enum(adjust, [0, 1, 2, 3, 4])
        t = read_terms(terms)
        cal = U.parse_calendar(calendar)
        C.date_of(U.adjust_day(cal, pay_ord(C.ord_of(date), t), adjust))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_PAYMENT_DATE, [date, terms, calendar, adjust])
        raise
      end

      # 年月 from_ym〜to_ym の月ごとの支払日の一覧。1,200 か月まで
      def payment_dates(from_ym, to_ym, terms, calendar, adjust)
        U.need_enum(adjust, [0, 1, 2, 3, 4])
        ya, ma = C.parse_ym(from_ym)
        yb, mb = C.parse_ym(to_ym)
        t = read_terms(terms)
        cal = U.parse_calendar(calendar)
        cnt = count_months(ya, ma, yb, mb)
        (0...[cnt, 0].max).map do |k|
          y, m = C.ym_add(ya, ma, k)
          C.date_of(U.adjust_day(cal, pay_ord(U.close_of(y, m, t.close), t), adjust))
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_PAYMENT_DATES, [from_ym, to_ym, terms, calendar, adjust])
        raise
      end

      # 手形のサイト（90日・3か月・90d・3m）の満期日
      def bill_due_date(date, site, calendar, adjust)
        U.need_enum(adjust, [0, 1, 2, 3, 4])
        s = U.squash(site)
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if s.empty?

        v, j = U.digits_at(s, 0, 6)
        rest = s[j..]
        if ['日', 'd', '日間'].include?(rest)
          kind = 'd'
        elsif ['m', 'か月', 'ヶ月', 'ケ月', 'カ月', 'ヵ月', '箇月', '月'].include?(rest)
          kind = 'm'
        else
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
        end
        raise B.invalid(nil, 'サイトは 1 以上です', error_code: ErrorCodes::BAD_TERM_LENGTH) if v < 1

        cal = U.parse_calendar(calendar)
        base = C.ord_of(date)
        if kind == 'd'
          raise B.range_error('日数は 3650 までです', error_code: ErrorCodes::TERM_TOO_LONG) if v > U::SITE_DAYS_MAX

          d = C.chk(base + v)
        else
          raise B.range_error('月数は 120 までです', error_code: ErrorCodes::TERM_TOO_LONG) if v > U::SITE_MONTHS_MAX

          d = U.add_months_ord(base, v, 0)
        end
        C.date_of(U.adjust_day(cal, d, adjust))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_BILL_DUE_DATE, [date, site, calendar, adjust])
        raise
      end
    end
  end
end
