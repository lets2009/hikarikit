# frozen_string_literal: true

module HikariKit
  module DatesTerms
    # 契約の期間・保証・更新・通知の期限（関数 id dates.terms.contract_end ほか）。
    # 期間 term は 1年・6か月・90日・2週間・1年6か月 など。first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない
    module Contract
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      U = Util
      KA = 'かヶケカヵ箇'

      module_function

      # 90日・90d・3か月・3m・1年・1年6か月・2週間・1週間3日 など → ['m' か 'd', 数]。月の仲間と日の仲間を混ぜると !PARSE。0 は !INVALID
      def parse_period(text)
        s = U.squash(text)
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if s.empty?

        i = 0
        months = nil
        days = nil
        last_rank = { 'm' => -1, 'd' => -1 }
        while i < s.length
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless U.digit?(s[i])

          v, j = U.digits_at(s, i, 7)
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if j >= s.length

          if s[j] == '年' || s[j] == 'y'
            grp = 'm'
            rank = 0
            mult = 12
            j += 1
          elsif KA.include?(s[j]) && s[j + 1, 1] == '月'
            grp = 'm'
            rank = 1
            mult = 1
            j += 2
          elsif s[j] == '月' || s[j] == 'm'
            grp = 'm'
            rank = 1
            mult = 1
            j += 1
          elsif s[j, 2] == '週間'
            grp = 'd'
            rank = 0
            mult = 7
            j += 2
          elsif s[j] == '週' || s[j] == 'w'
            grp = 'd'
            rank = 0
            mult = 7
            j += 1
          elsif s[j] == '日' || s[j] == 'd'
            grp = 'd'
            rank = 1
            mult = 1
            j += 1
          else
            raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
          end
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if rank <= last_rank[grp]

          last_rank[grp] = rank
          j += 1 if j < s.length && s[j] == '間' && !(rank.zero? && grp == 'd')
          if grp == 'm'
            months = (months || 0) + v * mult
          else
            days = (days || 0) + v * mult
          end
          i = j
        end
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if !months.nil? && !days.nil?

        unless months.nil?
          raise B.invalid(nil, '期間が 0 です', error_code: ErrorCodes::BAD_TERM_LENGTH) if months.zero?
          raise B.range_error('期間が長すぎます', error_code: ErrorCodes::TERM_TOO_LONG) if months > U::TERM_MONTHS_MAX

          return ['m', months]
        end
        raise B.invalid(nil, '期間が 0 です', error_code: ErrorCodes::BAD_TERM_LENGTH) if days.zero?
        raise B.range_error('期間が長すぎます', error_code: ErrorCodes::TERM_TOO_LONG) if days > U::TERM_DAYS_MAX

        ['d', days]
      end

      # base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。民法 143 条
      def period_end(base, kind, n)
        return C.chk(base + n - 1) if kind == 'd'

        y, m, d = C.from_ord(base)
        y2, m2 = C.ym_add(y, m, n)
        return C.to_ord(y2, m2, d) - 1 if d <= C.dim(y2, m2)

        C.to_ord(y2, m2, C.dim(y2, m2))
      end

      def need_first_day(first_day)
        U.need_enum(first_day, [0, 1])
      end

      # 期間の起算日（初日を入れるなら開始日、入れないなら翌日）
      def first_base(start, first_day)
        first_day.zero? ? start : C.chk(start + 1)
      end

      # 開始日 start から期間 term の契約が満了する日
      def contract_end(start, term, first_day)
        need_first_day(first_day)
        kind, n = parse_period(term)
        C.date_of(period_end(first_base(C.ord_of(start), first_day), kind, n))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_CONTRACT_END, [start, term, first_day])
        raise
      end

      # 引渡日 delivery の翌日から数えた保証期間の満了日
      def warranty_end(delivery, term)
        kind, n = parse_period(term)
        C.date_of(period_end(C.chk(C.ord_of(delivery) + 1), kind, n))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_WARRANTY_END, [delivery, term])
        raise
      end

      # 更新ごとの期間 term で n 回更新した後の満了日（10,000 回まで）
      def renewal_end(start, term, n, first_day)
        need_first_day(first_day)
        kind, k = parse_period(term)
        raise B.invalid(nil, '更新の回数が負です', error_code: ErrorCodes::BAD_COUNT) if n.negative?
        raise B.range_error('更新の回数は 10000 までです', error_code: ErrorCodes::TOO_MANY_RENEWALS) if n > U::RENEW_LIMIT

        e = period_end(first_base(C.ord_of(start), first_day), kind, k)
        n.times { e = period_end(C.chk(e + 1), kind, k) }
        C.date_of(e)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_RENEWAL_END, [start, term, n, first_day])
        raise
      end

      # 日 on を含む期間 [初日, 満了日]。on が start より前なら !INVALID
      def current_term(start, term, on, first_day)
        need_first_day(first_day)
        kind, k = parse_period(term)
        s = C.ord_of(start)
        o = C.ord_of(on)
        base = first_base(s, first_day)
        raise B.invalid(nil, '調べる日が開始日より前です', error_code: ErrorCodes::ON_BEFORE_START) if o < s

        frm = s
        e = period_end(base, kind, k)
        cnt = 0
        while e < o
          frm = C.chk(e + 1)
          e = period_end(frm, kind, k)
          cnt += 1
          raise B.range_error('更新の回数が 10000 を超えます', error_code: ErrorCodes::TOO_MANY_RENEWALS) if cnt > U::RENEW_LIMIT
        end
        [C.date_of(frm), C.date_of(e)]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_CURRENT_TERM, [start, term, on, first_day])
        raise
      end

      # 基準の日 base から notice（60日・3か月）さかのぼった通知の期限
      def notice_deadline(base, notice, end_mode, calendar, adjust)
        U.need_enum(end_mode, [0, 1, 2])
        U.need_enum(adjust, [0, 1, 2, 3, 4])
        kind, n = parse_period(notice)
        cal = U.parse_calendar(calendar)
        b = C.ord_of(base)
        d = kind == 'd' ? C.chk(b - n) : U.add_months_ord(b, -n, end_mode)
        C.date_of(U.adjust_day(cal, d, adjust))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TERMS_NOTICE_DEADLINE, [base, notice, end_mode, calendar, adjust])
        raise
      end
    end
  end
end
