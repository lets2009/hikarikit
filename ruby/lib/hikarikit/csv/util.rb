# frozen_string_literal: true

module HikariKit
  module Csv
    B = HikariKit::Bizcore
    DELIMS = { 0 => ',', 1 => "\t", 2 => ';', 3 => '|' }.freeze
    MAX_COL = 16_384
    MAX_ROW = 1_048_576
    MAX_RECORDS = 1_000_000
    NEWLINES = { 0 => "\r\n", 1 => "\n", 2 => "\r" }.freeze
    BOM = "﻿"

    # 区切り・引用・読み取りの内部の部品
    module Util
      module_function

      def delim(d)
        raise B.invalid(nil, '区切りの番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless DELIMS.key?(d)

        DELIMS[d]
      end

      def digits?(t)
        B.ascii_digits?(t)
      end

      def plain_number?(s)
        t = s.start_with?('-') ? s[1..] : s
        return false if t.empty?

        if t.include?('.')
          a, _, b = t.partition('.')
          return digits?(a) && digits?(b)
        end
        digits?(t)
      end

      def quote(s, d, mode)
        raise B.invalid(nil, '引用の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)

        need = s.include?(d) || s.include?('"') || s.include?("\r") || s.include?("\n")
        if mode == 1
          need = true
        elsif mode == 2
          need ||= !(s.empty? || plain_number?(s))
        end
        need ? "\"#{s.gsub('"', '""')}\"" : s
      end

      # text → [[項目…]…]。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字
      def parse_records(text, d)
        t = text.chars
        recs = []
        i = 0
        n = t.length
        while i < n
          row = []
          loop do
            if i < n && t[i] == '"'
              i += 1
              buf = []
              loop do
                raise B.parse_error('引用符が閉じていません', error_code: ErrorCodes::UNCLOSED_QUOTE) if i >= n

                c = t[i]
                if c == '"'
                  if i + 1 < n && t[i + 1] == '"'
                    buf << '"'
                    i += 2
                    next
                  end
                  i += 1
                  break
                end
                buf << c
                i += 1
              end
              row << buf.join
              raise B.parse_error('閉じ引用符のあとに余計な文字があります', error_code: ErrorCodes::TEXT_AFTER_QUOTE) if i < n && ![d, "\r", "\n"].include?(t[i])
            else
              j = i
              j += 1 while j < n && t[j] != d && t[j] != "\r" && t[j] != "\n"
              row << t[i...j].join
              i = j
            end
            if i < n && t[i] == d
              i += 1
              if i >= n
                row << ''
                break
              end
              next
            end
            break
          end
          recs << row
          raise B.range_error('行が多すぎます', error_code: ErrorCodes::TOO_MANY_RECORDS) if recs.length > MAX_RECORDS

          if i < n
            if t[i] == "\r"
              i += t[i + 1] == "\n" ? 2 : 1
            else
              i += 1
            end
          end
        end
        recs
      end

      def sheet_parse(text, delim, bom)
        d = delim(delim)
        text = text[1..] if bom && text.start_with?(BOM)
        parse_records(text, d)
      end
    end
  end
end
