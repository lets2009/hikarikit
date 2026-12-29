# frozen_string_literal: true

require 'date'

module HikariKit
  module Dates
    # 和暦（元号）の変換。
    #
    # 対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
    # 「元年」表記・英字表記・全角入力の読み取り・元号の期間外の厳密なエラーに対応する。
    module Wareki
      # 書式（シンボル）。
      #   :kanji     令和元年5月1日
      #   :kanji_num 令和1年5月1日
      #   :alpha     R1.5.1
      #   :alpha_pad R01.05.01
      STYLES = %i[kanji kanji_num alpha alpha_pad].freeze

      # 扱う最初の日
      MIN_DATE = Date.new(1873, 1, 1, Date::GREGORIAN)

      SHORT_KANJI = %w[明 大 昭 平 令].freeze
      private_constant :SHORT_KANJI

      module_function

      # 日付の元号。範囲外は DateError（:range）。
      def era_of(date)
        raise DateError.new(:range, "1873-01-01 より前は扱えません", error_code: ErrorCodes::WAREKI_OUT_OF_RANGE) if date < MIN_DATE

        Era.values.reverse_each do |e|
          return e if date >= e.start
        end
        raise 'unreachable'
      end

      # 和暦の年（元年は 1）。
      def era_year(date)
        date.year - era_of(date).start.year + 1
      end

      # 元号・和暦年・月・日 → 日付。
      # その元号の期間に無い日付（平成31年5月1日 など）は DateError（:invalid）。
      def to_date(era, era_year, month, day)
        raise DateError.new(:invalid, "和暦の年が不正です", error_code: ErrorCodes::BAD_ERA_YEAR) if era_year < 1 || era_year > 9999 - era.start.year + 1

        y = era.start.year + era_year - 1
        if month < 1 || month > 12 || day < 1 || day > days_in_month(y, month)
          raise DateError.new(:invalid, "存在しない日付です", error_code: ComErrorCodes::NO_SUCH_DATE)
        end

        d = Date.new(y, month, day, Date::GREGORIAN)
        raise DateError.new(:range, "1873-01-01 より前は扱えません", error_code: ErrorCodes::WAREKI_OUT_OF_RANGE) if d < MIN_DATE
        if era_of(d) != era
          raise DateError.new(:invalid, "#{era.kanji}の期間外です", error_code: ErrorCodes::OUTSIDE_ERA)
        end

        d
      end

      # 和暦の文字列にする。style は STYLES のどれか（既定は :kanji）。
      def format(date, style = :kanji)
        era = era_of(date)
        ey = era_year(date)
        m = date.month
        d = date.day
        case style
        when :kanji
          "#{era.kanji}#{ey == 1 ? '元' : ey.to_s}年#{m}月#{d}日"
        when :kanji_num
          "#{era.kanji}#{ey}年#{m}月#{d}日"
        when :alpha
          "#{era.letter}#{ey}.#{m}.#{d}"
        when :alpha_pad
          Kernel.format('%s%02d.%02d.%02d', era.letter, ey, m, d)
        else
          raise ArgumentError, "書式が不正です: #{style.inspect}"
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_FORMAT, [date, style])
        raise
      end

      # 和暦の文字列を読む。
      #
      #   令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日
      #   R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 / Ｒ１．５．１（全角も可・空白は無視）
      #
      # 読めない形は :parse、元号の期間外・存在しない日付は :invalid、範囲外は :range の DateError。
      def parse(text)
        raise parse_error(text) if text.nil?

        s = normalize(text)
        if s.match?(/\A[1-5][0-9]{6}\z/)
          # 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
          s = "#{Era.values[s[0].to_i - 1].letter}#{s[1, 2]}.#{s[3, 2]}.#{s[5, 2]}"
        end
        pos = [0]

        era = nil
        Era.values.each do |e|
          if s.start_with?(e.kanji)
            era = e
            pos[0] = e.kanji.length
            break
          end
        end
        if era.nil?
          Era.values.each_with_index do |e, i|
            if s.start_with?(SHORT_KANJI[i])
              era = e
              pos[0] = 1
              break
            end
          end
        end
        if era.nil? && !s.empty? && s[0].ord < 0x80
          c = s[0].upcase
          Era.values.each do |e|
            if c == e.letter
              era = e
              pos[0] = 1
              break
            end
          end
        end
        raise parse_error(text) if era.nil?

        if s[pos[0]] == '元'
          ey = 1
          pos[0] += 1
        else
          ey = read_number(s, pos, text)
        end
        sep1 = read_separator(s, pos, '年')
        raise parse_error(text) if sep1 == 0

        m = read_number(s, pos, text)
        sep2 = read_separator(s, pos, '月')
        raise parse_error(text) if sep2 == 0 || sep1 != sep2

        d = read_number(s, pos, text)
        pos[0] += 1 if sep1 == 1 && s[pos[0]] == '日'
        raise parse_error(text) if pos[0] != s.length

        to_date(era, ey, m, d)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_WAREKI_PARSE, [text])
        raise
      end

      # 全角英数記号→半角、空白を除く
      def normalize(text)
        out = []
        text.each_char do |c|
          next if c == ' ' || c == "\t" || c == "\r" || c == "\n" || c == '　'

          o = c.ord
          c = (o - 0xFF01 + 0x21).chr(Encoding::UTF_8) if o >= 0xFF01 && o <= 0xFF5E
          out << c
        end
        out.join
      end

      def read_number(s, pos, original)
        p = pos[0]
        v = 0
        n = 0
        while p < s.length && s[p] >= '0' && s[p] <= '9' && s[p].ord < 0x80
          raise parse_error(original) if n >= 4

          v = v * 10 + (s[p].ord - 48)
          p += 1
          n += 1
        end
        raise parse_error(original) if n == 0

        pos[0] = p
        v
      end

      # 1=漢字, 2=記号, 0=なし
      def read_separator(s, pos, kanji)
        return 0 if pos[0] >= s.length

        c = s[pos[0]]
        if c == kanji
          pos[0] += 1
          return 1
        end
        if c == '.' || c == '/' || c == '-'
          pos[0] += 1
          return 2
        end
        0
      end

      def parse_error(text)
        DateError.new(:parse, "和暦として読めません", error_code: ErrorCodes::WAREKI_UNREADABLE)
      end

      def days_in_month(y, m)
        case m
        when 2 then (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 ? 29 : 28
        when 4, 6, 9, 11 then 30
        else 31
        end
      end

      private_class_method :normalize, :read_number, :read_separator, :parse_error, :days_in_month
    end
  end
end
