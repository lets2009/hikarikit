# frozen_string_literal: true

module HikariKit
  module TimeCalc
    # 時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。時刻は HH:MM の文字列。
    module Clock
      B = HikariKit::Bizcore
      T = TextUtil
      CLOCK_MAX = 2879
      ADD_LIMIT = 10**7

      module_function

      # HH:MM（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分
      def clock_minutes(text)
        raise B.invalid(nil, 'HH:MM の形ではありません', error_code: ErrorCodes::CLOCK_FORMAT) unless text.length == 5 && text[2] == ':' && T.digits?(text[0, 2]) && T.digits?(text[3..])

        h = text[0, 2].to_i
        m = text[3..].to_i
        raise B.invalid(nil, '分は 00〜59 です', error_code: ErrorCodes::MINUTE_OVER_59) if m > 59
        raise B.range_error('時は 00〜47 です', error_code: ErrorCodes::CLOCK_HOUR_OUT_OF_RANGE) if h > 47

        h * 60 + m
      end

      def format_clock(t)
        Kernel.format('%02d:%02d', t / 60, t % 60)
      end

      # 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を HH:MM にする
      def parse(text)
        s = T.read_text(text)
        ampm = nil
        if s.start_with?('午前')
          ampm = 0
          s = s[2..]
        elsif s.start_with?('午後')
          ampm = 1
          s = s[2..]
        end
        if s.include?(':')
          h, _, mm = s.partition(':')
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless h.length.between?(1, 2) && T.digits?(h) && mm.length == 2 && T.digits?(mm)

          hh = h.to_i
          m = mm.to_i
        elsif s.include?('時')
          h, _, rest = s.partition('時')
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE) unless h.length.between?(1, 2) && T.digits?(h)

          hh = h.to_i
          if rest.empty?
            m = 0
          elsif rest == '半'
            m = 30
          elsif rest.end_with?('分') && (rest.length - 1).between?(1, 2) && T.digits?(rest[0...-1])
            m = rest[0...-1].to_i
          else
            raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
          end
        elsif s.length == 4 && T.digits?(s) && ampm.nil?
          hh = s[0, 2].to_i
          m = s[2..].to_i
        else
          raise B.parse_error(error_code: ErrorCodes::UNREADABLE)
        end
        raise B.invalid(nil, '分は 00〜59 です', error_code: ErrorCodes::MINUTE_OVER_59) if m > 59

        if ampm
          raise B.invalid(nil, '午前・午後は 0〜11 時です', error_code: ErrorCodes::BAD_AMPM_HOUR) if hh > 11

          hh += 12 * ampm
        elsif hh > 47
          raise B.range_error('時は 00〜47 です', error_code: ErrorCodes::CLOCK_HOUR_OUT_OF_RANGE)
        end
        format_clock(hh * 60 + m)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_PARSE, [text])
        raise
      end

      # 時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）
      def format(time, style)
        raise B.invalid(nil, '書き方の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless style.between?(0, 4)

        t = clock_minutes(time)
        h = t / 60
        m = t % 60
        case style
        when 0 then Kernel.format('%02d:%02d', h, m)
        when 1 then Kernel.format('%d:%02d', h, m)
        when 2 then "#{h}時#{m}分"
        when 3
          if m.zero?
            "#{h}時"
          elsif m == 30
            "#{h}時半"
          else
            "#{h}時#{m}分"
          end
        else
          raise B.range_error('午前・午後は 24 時未満だけです', error_code: ErrorCodes::AMPM_NOT_ALLOWED) if h >= 24

          "#{h < 12 ? '午前' : '午後'}#{h % 12}時#{m}分"
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_FORMAT, [time, style])
        raise
      end

      def to_minutes(time)
        clock_minutes(time)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_TO_MINUTES, [time])
        raise
      end

      def from_minutes(minutes)
        raise B.range_error('分は 0〜2879 です', error_code: ErrorCodes::CLOCK_RESULT_OUT_OF_RANGE) if minutes.negative? || minutes > CLOCK_MAX

        format_clock(minutes)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_FROM_MINUTES, [minutes])
        raise
      end

      # 2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす
      def diff_minutes(from_time, to_time, overnight)
        x = clock_minutes(from_time)
        y = clock_minutes(to_time)
        if y < x
          raise B.invalid(nil, '終了が開始より前です', error_code: ErrorCodes::TIME_PERIOD_REVERSED) unless overnight

          return y + 1440 - x
        end
        y - x
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_DIFF_MINUTES, [from_time, to_time, overnight])
        raise
      end

      # 時刻に分（負も可）を足す
      def add_minutes(time, minutes)
        t = clock_minutes(time)
        raise B.range_error('分が大きすぎます', error_code: ErrorCodes::ADD_MINUTES_TOO_LARGE) if minutes.abs > ADD_LIMIT

        r = t + minutes
        raise B.range_error('結果が 00:00〜47:59 の外です', error_code: ErrorCodes::CLOCK_RESULT_OUT_OF_RANGE) if r.negative? || r > CLOCK_MAX

        format_clock(r)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_ADD_MINUTES, [time, minutes])
        raise
      end

      # 2 つの時間帯の重なる分。開始が終了より後なら !INVALID
      def overlap_minutes(a_from, a_to, b_from, b_to)
        x1 = clock_minutes(a_from)
        x2 = clock_minutes(a_to)
        y1 = clock_minutes(b_from)
        y2 = clock_minutes(b_to)
        raise B.invalid(nil, '開始が終了より後です', error_code: ErrorCodes::TIME_PERIOD_REVERSED) if x1 > x2 || y1 > y2

        [0, [x2, y2].min - [x1, y1].max].max
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLOCK_OVERLAP_MINUTES, [a_from, a_to, b_from, b_to])
        raise
      end
    end
  end
end
