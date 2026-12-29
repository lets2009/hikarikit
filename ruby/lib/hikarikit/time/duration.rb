# frozen_string_literal: true

module HikariKit
  module TimeCalc
    # 時間（長さ）。分の整数で持つ（0〜5,999,999 分＝99999 時間 59 分）。
    module Duration
      B = HikariKit::Bizcore
      T = TextUtil
      DUR_MAX = 5_999_999
      SEC_MAX = (DUR_MAX + 1) * 60 - 1

      module_function

      # 時間の書き方 → 分（上限は呼ぶ側が見る。7 桁の分だけ先に !RANGE）
      def duration_minutes(text)
        s = T.read_text(text)
        if s.include?(':')
          h, _, mm = s.partition(':')
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless h.length.between?(1, 5) && T.digits?(h) && mm.length == 2 && T.digits?(mm)
          raise B.invalid(nil, '分は 00〜59 です', error_code: ErrorCodes::MINUTE_OVER_59) if mm.to_i > 59

          return h.to_i * 60 + mm.to_i
        end
        if s.include?('時間')
          hp, _, rest = s.partition('時間')
          if hp.include?('.')
            ip, _, fp = hp.partition('.')
            raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if !rest.empty? || !T.digits?(ip) || ip.length > 5 || !T.digits?(fp)
            raise B.invalid(nil, '小数点以下は 4 桁までです', error_code: B::ErrorCodes::TOO_MANY_DECIMALS) if fp.length > 4

            d = 10**fp.length
            num = (ip.to_i * d + fp.to_i) * 60
            raise B.invalid(nil, '分で割り切れません（丸めるなら from_decimal）', error_code: ErrorCodes::NOT_WHOLE_MINUTE) unless (num % d).zero?

            return num / d
          end
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless T.digits?(hp) && hp.length <= 5

          h = hp.to_i
          return h * 60 if rest.empty?
          return h * 60 + 30 if rest == '半'

          if rest.end_with?('分') && (rest.length - 1).between?(1, 2) && T.digits?(rest[0...-1])
            m = rest[0...-1].to_i
            raise B.invalid(nil, '分は 0〜59 です', error_code: ErrorCodes::MINUTE_OVER_59) if m > 59

            return h * 60 + m
          end
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
        end
        if s.end_with?('分') && (s.length - 1).between?(1, 7) && T.digits?(s[0...-1])
          v = s[0...-1].to_i
          raise B.range_error('時間が大きすぎます', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if v > DUR_MAX

          return v
        end
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
      end

      # 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする
      def parse(text)
        v = duration_minutes(text)
        raise B.range_error('時間が大きすぎます', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if v > DUR_MAX # nocov: 読み取れる書き方の最大は 5999999 分（99999:59）で、上限に等しい

        v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_PARSE, [text])
        raise
      end

      # 分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く
      def format(minutes, style)
        raise B.invalid(nil, '書き方の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless style.between?(0, 3)
        raise B.range_error('分は 0〜5999999 です', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if minutes.negative? || minutes > DUR_MAX

        h = minutes / 60
        m = minutes % 60
        case style
        when 0 then Kernel.format('%d:%02d', h, m)
        when 1 then Kernel.format('%02d:%02d', h, m)
        when 2 then "#{h}時間#{m}分"
        else
          if h.zero?
            "#{m}分"
          elsif m.zero?
            "#{h}時間"
          else
            "#{h}時間#{m}分"
          end
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_FORMAT, [minutes, style])
        raise
      end

      # 分を小数の時間にする（例: 465 分 → 7.75）
      def to_decimal(minutes, digits, mode)
        B.check_round_mode(mode)
        raise B.invalid(nil, '桁数は 0〜4 です', error_code: ErrorCodes::BAD_DECIMAL_DIGITS) if digits.negative? || digits > 4
        raise B.range_error('分は 0〜5999999 です', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if minutes.negative? || minutes > DUR_MAX

        d = 10**digits
        v = B.round_div(minutes * d, 60, mode)
        return v.to_s if digits.zero?

        Kernel.format('%d.%0*d', v / d, digits, v % d)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_TO_DECIMAL, [minutes, digits, mode])
        raise
      end

      # 小数の時間（7.75。全角数字も読む）を分にする。小数点以下は 4 桁まで
      def from_decimal(text, mode)
        B.check_round_mode(mode)
        s = T.read_text(text)
        ip, dot, fp = s.partition('.')
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) if !T.digits?(ip) || (!dot.empty? && !T.digits?(fp))
        raise B.invalid(nil, '小数点以下は 4 桁までです', error_code: B::ErrorCodes::TOO_MANY_DECIMALS) if fp.length > 4
        raise B.range_error('時間が大きすぎます', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if ip.length > 5

        d = 10**fp.length
        B.round_div((ip.to_i * d + (dot.empty? ? 0 : fp.to_i)) * 60, d, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_FROM_DECIMAL, [text, mode])
        raise
      end

      # H:MM:SS を秒にする（全角数字も読む）
      def hms_to_seconds(text)
        s = T.read_text(text)
        parts = s.split(':', -1)
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless parts.length == 3

        h, m, sec = parts
        raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless h.length.between?(1, 5) && T.digits?(h) && m.length == 2 && T.digits?(m) && sec.length == 2 && T.digits?(sec)
        raise B.invalid(nil, '分・秒は 00〜59 です', error_code: ErrorCodes::MINUTE_OVER_59) if m.to_i > 59 || sec.to_i > 59

        h.to_i * 3600 + m.to_i * 60 + sec.to_i
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_HMS_TO_SECONDS, [text])
        raise
      end

      # 秒を H:MM:SS にする。0〜359,999,999 秒の外は !RANGE
      def seconds_to_hms(seconds)
        raise B.range_error('秒は 0〜359999999 です', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if seconds.negative? || seconds > SEC_MAX

        Kernel.format('%d:%02d:%02d', seconds / 3600, seconds / 60 % 60, seconds % 60)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_SECONDS_TO_HMS, [seconds])
        raise
      end

      # 分を unit 分（1〜1440）の単位に丸める
      def round_minutes(minutes, unit, mode)
        B.check_round_mode(mode)
        raise B.invalid(nil, '単位は 1〜1440 分です', error_code: ErrorCodes::BAD_ROUND_UNIT) if unit < 1 || unit > 1440
        raise B.range_error('分は 0〜5999999 です', error_code: ErrorCodes::DURATION_OUT_OF_RANGE) if minutes.negative? || minutes > DUR_MAX

        B.round_div(minutes, unit, mode) * unit
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DURATION_ROUND_MINUTES, [minutes, unit, mode])
        raise
      end
    end
  end
end
