# frozen_string_literal: true

module HikariKit
  module TimeCalc
    # 日時（YYYY-MM-DD HH:MM）の足し引き。0001-01-01 00:00〜9999-12-31 23:59。
    module DateTime
      B = HikariKit::Bizcore
      C = HikariKit::DatesCalc::Core
      T = TextUtil
      ADD_LIMIT = 10**10

      module_function

      # YYYY-MM-DD HH:MM（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID
      def parse_dt(s)
        raise B.invalid(nil, 'YYYY-MM-DD HH:MM の形ではありません', error_code: ErrorCodes::DATETIME_FORMAT) unless s.length == 16 && s[10] == ' ' && s[13] == ':' && T.digits?(s[11, 2]) && T.digits?(s[14..])

        n = C.parse_iso(s[0, 10])
        h = s[11, 2].to_i
        m = s[14..].to_i
        raise B.invalid(nil, '時刻が不正です', error_code: ErrorCodes::BAD_DATETIME_TIME) if h > 23 || m > 59

        n * 1440 + h * 60 + m
      end

      # 日時に分（負も可）を足す
      def add_minutes(datetime_text, minutes)
        t = parse_dt(datetime_text)
        raise B.range_error('分が大きすぎます', error_code: ErrorCodes::ADD_MINUTES_TOO_LARGE) if minutes.abs > ADD_LIMIT

        t += minutes
        n, hm = t.divmod(1440)
        raise B.range_error('日時が範囲の外です', error_code: ErrorCodes::DATETIME_OUT_OF_RANGE) if n < C::MIN_ORD || n > C::MAX_ORD

        format('%s %02d:%02d', C.fmt_date(n), hm / 60, hm % 60)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DATETIME_ADD_MINUTES, [datetime_text, minutes])
        raise
      end

      # 2 つの日時の間の分（終了 − 開始。終了が前なら負）
      def diff_minutes(from_datetime, to_datetime)
        a = parse_dt(from_datetime)
        b = parse_dt(to_datetime)
        b - a
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DATETIME_DIFF_MINUTES, [from_datetime, to_datetime])
        raise
      end
    end
  end
end
