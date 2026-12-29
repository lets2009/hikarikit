# frozen_string_literal: true

module HikariKit
  module DatesText
    # 日付の読み書き（関数 id dates.text.*）。
    #
    # 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
    # 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。例外は HikariKit::DatesCalc::DateError（日付モジュールの例外と同じもの）。
    class DateText
      C = HikariKit::DatesCalc::Core

      # format_range の書式
      RANGE_SEIREKI = 0 # 2026年4月1日〜2027年3月31日
      RANGE_SEIREKI_SHORT = 1 # 2026年4月1日〜30日（同じ年・月を省く）
      RANGE_WAREKI = 2 # 令和8年4月1日〜令和9年3月31日
      RANGE_WAREKI_SHORT = 3
      # format_year_month の書式
      YM_SEIREKI = 0 # 2026年12月
      YM_WAREKI = 1 # 令和8年12月
      YM_ABBR = 2 # R8.12
      YM_ABBR_ZERO = 3 # R08.12

      WS = " \t\r\n　"
      KPOS = '〇一二三四五六七八九'
      KDIGIT = '一二三四五六七八九'
      KALL = "#{KPOS}十百千".freeze
      TOKENS = %w[yyyy yy mm m dddd ddd dd d ggg gg g ee e E aaaa aaa].each_with_index
                                                                    .sort_by { |t, i| [-t.length, i] }
                                                                    .map(&:first).freeze

      class << self
        # 西暦・和暦・漢数字・曜日つきの日付を読んで Date にする。
        def parse_date(text)
          C.date_of(parse_date_ord(text))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TEXT_PARSE_DATE, [text])
          raise
        end

        # Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。
        def format_date(date, pattern)
          raise C.invalid('書式は文字列で指定してください') unless pattern.is_a?(String)

          format_date_ord(C.ord_of(date), pattern)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TEXT_FORMAT_DATE, [date, pattern])
          raise
        end

        # 期間を文字にする。from が後なら INVALID。
        def format_range(from_date, to_date, style = 0)
          format_range_ord(C.ord_of(from_date, 'from'), C.ord_of(to_date, 'to'), style)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TEXT_FORMAT_RANGE, [from_date, to_date, style])
          raise
        end

        # 年月を読んで YYYY-MM にする。
        def parse_year_month(text)
          raise C.parse_error unless text.is_a?(String)

          s = squeeze_ws(strip_ws(norm(text)))
          s = s[0...-1] if s.length > 1 && '分度'.include?(s[-1]) # 決め: `分` `度` はどの書き方の後ろにもつけてよい
          raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if s.empty?

          era, yv, m, = scan(s, false)
          raise C.invalid(error_code: HikariKit::DatesCalc::ErrorCodes::BAD_MONTH) if m < 1 || m > 12

          if era.nil?
            raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if yv < 1 || yv > 9999

            return C.fmt_ym(yv, m)
          end
          raise C.invalid(error_code: HikariKit::Dates::ErrorCodes::BAD_ERA_YEAR) if yv < 1

          gy = C.from_ord(era[3])[0] + yv - 1
          first = C.to_ord(gy, m, 1)
          last = C.to_ord(gy, m, C.dim(gy, m))
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if last < C::WAREKI_MIN_ORD
          # 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
          raise C.invalid(error_code: HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if last < era[3] || (!era[4].nil? && first > era[4])
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if first > C::WAREKI_MAX_ORD

          C.fmt_ym(gy, m)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TEXT_PARSE_YEAR_MONTH, [text])
          raise
        end

        # YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）。
        def format_year_month(ym, style = 0)
          y, m = C.parse_ym(ym)
          return "#{y}年#{m}月" if style == 0
          raise C.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [1, 2, 3].include?(style)

          last = C.to_ord(y, m, C.dim(y, m)) # 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
          e, ey = C.era_parts(last)
          return "#{e[0]}#{era_year_text(ey)}年#{m}月" if style == 1
          return "#{e[1]}#{ey}.#{m}" if style == 2

          format('%s%02d.%02d', e[1], ey, m)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TEXT_FORMAT_YEAR_MONTH, [ym, style])
          raise
        end

        private

        # 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。
        def norm(text)
          text.each_char.map do |c|
            o = c.ord
            o >= 0xFF01 && o <= 0xFF5E ? (o - 0xFEE0).chr(Encoding::UTF_8) : c
          end.join
        end

        def ws?(c)
          WS.include?(c)
        end

        def strip_ws(s)
          i = 0
          j = s.length
          i += 1 while i < j && ws?(s[i])
          j -= 1 while j > i && ws?(s[j - 1])
          s[i...j]
        end

        # 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば nil
        def weekday_token(tok)
          wk = C::WD_KANJI
          return wk.index(tok) + 1 if tok.length == 1 && wk.include?(tok)
          return wk.index(tok[0]) + 1 if tok.length == 3 && wk.include?(tok[0]) && tok[1..] == '曜日'

          low = tok.downcase(:ascii)
          7.times do |i|
            return i + 1 if low == C::WD_EN3[i].downcase || low == C::WD_EN[i].downcase
          end
          nil
        end

        # 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。
        def squeeze_ws(s)
          out = +''
          s.each_char.with_index do |c, i|
            if ws?(c)
              if i > 0 && i < s.length - 1
                a = s[i - 1]
                j = i + 1
                j += 1 while j < s.length && ws?(s[j])
                b = j < s.length ? s[j] : ''
                raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if (a.between?('0', '9') || KALL.include?(a)) && (b.between?('0', '9') || KALL.include?(b))
              end
              next
            end
            out << c
          end
          out
        end

        # 末尾の曜日を取り除く。[残り, ISO の曜日 or nil]。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
        # かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
        def strip_weekday(s)
          if s.end_with?(')')
            i = s.rindex('(')
            unless i.nil?
              w = weekday_token(s[(i + 1)...-1])
              return [strip_ws(s[0, i]), w] unless w.nil?
            end
          end
          return [strip_ws(s[0...-3]), C::WD_KANJI.index(s[-3]) + 1] if s.length >= 3 && s.end_with?('曜日') && C::WD_KANJI.include?(s[-3])

          [s, nil]
        end

        # 漢数字の並びの値。[値, 形] 形は [:pos, 文字数] か [:place, 千があるか]。読めなければ nil。
        # 位取り（二千二十六・十二）と、〇 の並べ書き（二〇二六・一二）の両方。両方の混在は読めない。
        def kanji_value(tok)
          if tok.each_char.all? { |c| KPOS.include?(c) }
            v = 0
            tok.each_char { |c| v = v * 10 + KPOS.index(c) }
            return [v, [:pos, tok.length]]
          end
          pos = 0
          total = 0
          has_sen = false
          [['千', 1000], ['百', 100], ['十', 10]].each do |unit, mult|
            if pos + 1 < tok.length && KDIGIT.include?(tok[pos]) && tok[pos + 1] == unit
              total += KPOS.index(tok[pos]) * mult
              pos += 2
              has_sen ||= unit == '千'
            elsif pos < tok.length && tok[pos] == unit
              total += mult
              pos += 1
              has_sen ||= unit == '千'
            end
          end
          if pos < tok.length && KDIGIT.include?(tok[pos])
            total += KPOS.index(tok[pos])
            pos += 1
          end
          return nil if pos != tok.length

          [total, [:place, has_sen]]
        end

        # 数を読む。[種類 :a|:k, 値, 形, 次の位置] か nil（数でなければ）。漢数字の文法違反は PARSE。
        def read_num(s, i)
          return nil if i >= s.length

          c = s[i]
          if c.between?('0', '9')
            j = i
            j += 1 while j < s.length && s[j].between?('0', '9')
            return [:a, s[i...j].to_i, j - i, j]
          end
          if KALL.include?(c)
            j = i
            j += 1 while j < s.length && KALL.include?(s[j])
            r = kanji_value(s[i...j])
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if r.nil?

            return [:k, r[0], r[1], j]
          end
          nil
        end

        # 元号の書き出し。[元号, 読んだ長さ] か [nil, 0]
        def read_era_prefix(s)
          C::ERAS.each { |e| return [e, 2] if s.start_with?(e[0]) }
          C::ERAS.each { |e| return [e, 1] if s.start_with?(e[2]) }
          if !s.empty? && s[0].match?(/\A[A-Za-z]\z/)
            C::ERAS.each { |e| return [e, 1] if s[0].upcase == e[1] }
          end
          [nil, 0]
        end

        # 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE）
        def greg_year_ok?(tok)
          kind, _, form, = tok
          return form == 4 if kind == :a

          (form[0] == :pos && form[1] == 4) || (form[0] == :place && form[1])
        end

        def starts_at?(s, i, str)
          s[i, str.length] == str
        end

        # 日付（年月日）か年月の書き方を読む。意味の検査はしない。[元号 or nil, 年 or 元年を 1, 月, 日 or nil]
        def scan(s, with_day)
          return [nil, s[0, 4].to_i, s[4, 2].to_i, s[6, 2].to_i] if with_day && s.length == 8 && C.isdig(s)
          return [nil, s[0, 4].to_i, s[4, 2].to_i, nil] if !with_day && s.length == 6 && C.isdig(s)

          era, i = read_era_prefix(s)
          gan = false
          if !era.nil?
            if starts_at?(s, i, '元')
              gan = true
              yv = 1
              ykind = :g
              i += 1
            else
              t = read_num(s, i)
              raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t.nil?
              raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t[0] == :a && t[2] > 3

              ykind = t[0]
              yv = t[1]
              i = t[3]
            end
          else
            t = read_num(s, i)
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t.nil? || !greg_year_ok?(t)

            ykind = t[0]
            yv = t[1]
            i = t[3]
          end
          raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if i >= s.length

          sep = s[i]
          if sep == '年'
            marker = true
          elsif './-'.include?(sep) && !gan && ykind == :a
            marker = false # 記号の区切りは半角の数だけ
          else
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE)
          end
          i += 1
          t = read_num(s, i)
          raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t.nil? || (t[0] == :a && t[2] > 2) || (!marker && t[0] != :a)

          mv = t[1]
          i = t[3]
          dv = nil
          if marker
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE) unless starts_at?(s, i, '月')

            i += 1
            if with_day
              t = read_num(s, i)
              raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t.nil? || (t[0] == :a && t[2] > 2)

              dv = t[1]
              i = t[3]
              raise C.parse_error(error_code: ErrorCodes::UNREADABLE) unless starts_at?(s, i, '日')

              i += 1
            end
          elsif with_day
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE) unless starts_at?(s, i, sep)

            t = read_num(s, i + 1)
            raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if t.nil? || t[0] != :a || t[2] > 2

            dv = t[1]
            i = t[3]
          end
          raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if i != s.length

          [era, yv, mv, dv]
        end

        def resolve_date(era, yv, m, d)
          if era.nil?
            raise C.invalid(error_code: ComErrorCodes::NO_SUCH_DATE) if m < 1 || m > 12 || d < 1 || d > C.dim(yv, m)
            raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::YEAR_OUT_OF_RANGE) if yv < 1 || yv > 9999

            return C.to_ord(yv, m, d)
          end
          raise C.invalid(error_code: HikariKit::Dates::ErrorCodes::BAD_ERA_YEAR) if yv < 1

          gy = C.from_ord(era[3])[0] + yv - 1
          raise C.invalid(error_code: ComErrorCodes::NO_SUCH_DATE) if m < 1 || m > 12 || d < 1 || d > C.dim(gy, m)

          n = C.to_ord(gy, m, d)
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if n < C::WAREKI_MIN_ORD
          raise C.invalid(error_code: HikariKit::Dates::ErrorCodes::OUTSIDE_ERA) if n < era[3] || (!era[4].nil? && n > era[4])
          raise C.range_error(error_code: HikariKit::Dates::ErrorCodes::WAREKI_OUT_OF_RANGE) if n > C::WAREKI_MAX_ORD

          n
        end

        def parse_date_ord(text)
          raise C.parse_error unless text.is_a?(String)

          s = strip_ws(norm(text))
          s, wd = strip_weekday(s)
          raise C.parse_error(error_code: ErrorCodes::UNREADABLE) if s.empty?

          s = squeeze_ws(s)
          era, yv, m, d = scan(s, true)
          n = resolve_date(era, yv, m, d)
          raise C.invalid(error_code: ErrorCodes::WEEKDAY_MISMATCH) if !wd.nil? && C.iso_wd(n) != wd # 曜日が日付と合わない

          n
        end

        def era_year_text(ey)
          ey == 1 ? '元' : ey.to_s
        end

        def format_date_ord(n, pattern)
          y, m, d = C.from_ord(n)
          wd = C.iso_wd(n) - 1
          out = +''
          i = 0
          while i < pattern.length
            c = pattern[i]
            if c == '"'
              j = pattern.index('"', i + 1)
              raise C.invalid(error_code: ErrorCodes::UNCLOSED_QUOTE) if j.nil? # 決め: 閉じていない引用符は INVALID

              out << pattern[(i + 1)...j]
              i = j + 1
              next
            end
            tok = TOKENS.find { |t| starts_at?(pattern, i, t) }
            if tok.nil?
              out << c
              i += 1
              next
            end
            i += tok.length
            out << case tok
                   when 'yyyy' then format('%04d', y)
                   when 'yy' then format('%02d', y % 100)
                   when 'm' then m.to_s
                   when 'mm' then format('%02d', m)
                   when 'd' then d.to_s
                   when 'dd' then format('%02d', d)
                   when 'dddd' then C::WD_EN[wd]
                   when 'ddd' then C::WD_EN3[wd]
                   when 'aaaa' then "#{C::WD_KANJI[wd]}曜日"
                   when 'aaa' then C::WD_KANJI[wd]
                   else
                     e, ey = C.era_parts(n)
                     case tok
                     when 'ggg' then e[0]
                     when 'gg' then e[2]
                     when 'g' then e[1]
                     when 'e' then ey.to_s
                     when 'ee' then format('%02d', ey)
                     else era_year_text(ey) # E
                     end
                   end
          end
          out
        end

        def format_range_ord(a, b, style)
          raise C.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2, 3].include?(style)
          raise C.invalid(error_code: HikariKit::DatesCalc::ErrorCodes::END_BEFORE_START) if a > b

          if style <= 1
            ay, am, ad = C.from_ord(a)
            by, bm, bd = C.from_ord(b)
            left = "#{ay}年#{am}月#{ad}日"
            return left if style == 1 && a == b # 同じ日なら日付 1 つだけ

            right = if style == 0 || ay != by
                      "#{by}年#{bm}月#{bd}日"
                    elsif am != bm
                      "#{bm}月#{bd}日"
                    else
                      "#{bd}日"
                    end
            return "#{left}〜#{right}"
          end
          ea, eya = C.era_parts(a)
          eb, eyb = C.era_parts(b)
          am, ad = C.from_ord(a)[1, 2]
          bm, bd = C.from_ord(b)[1, 2]
          left = "#{ea[0]}#{era_year_text(eya)}年#{am}月#{ad}日"
          return left if style == 3 && a == b

          right = if style == 2 || !ea.equal?(eb) || eya != eyb
                    "#{eb[0]}#{era_year_text(eyb)}年#{bm}月#{bd}日"
                  elsif am != bm
                    "#{bm}月#{bd}日"
                  else
                    "#{bd}日"
                  end
          "#{left}〜#{right}"
        end
      end
    end
  end
end
