# frozen_string_literal: true

module HikariKit
  module Csv
    # CSV 全体の読み書き
    module Sheet
      module_function

      # CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE
      def parse(text, delim, bom)
        Util.sheet_parse(text, delim, bom)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_PARSE, [text, delim, bom])
        raise
      end

      # 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）
      def format(table, delim, newline, mode, flags)
        d = Util.delim(delim)
        raise B.invalid(nil, '改行の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless NEWLINES.key?(newline)
        raise B.invalid(nil, 'flags が不正です', error_code: ErrorCodes::BAD_FLAGS) if flags.negative? || flags > 3

        nl = NEWLINES[newline]
        body = table.map { |row| row.map { |c| Util.quote(c, d, mode) }.join(d) }.join(nl)
        body += nl if (flags & 2) != 0 && !table.empty?
        ((flags & 1) != 0 ? BOM : '') + body
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_FORMAT, [table, delim, newline, mode, flags])
        raise
      end

      # 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）
      def detect_delimiter(text)
        text = text[1..] if text.start_with?(BOM)
        t = text.chars
        counts = { 0 => 0, 1 => 0, 2 => 0, 3 => 0 }
        inq = false
        i = 0
        while i < t.length
          c = t[i]
          if c == '"'
            if inq && t[i + 1] == '"'
              i += 2
              next
            end
            inq = !inq
          elsif !inq
            if "\r\n".include?(c)
              break if counts.values.any?(&:positive?)
            else
              DELIMS.each { |k, dc| counts[k] += 1 if c == dc }
            end
          end
          i += 1
        end
        best = 0
        bc = counts[0]
        [1, 2, 3].each do |k|
          if counts[k] > bc
            best = k
            bc = counts[k]
          end
        end
        best
      end

      # 件数（BOM は読み飛ばす）
      def record_count(text, delim)
        Util.sheet_parse(text, delim, true).length
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_RECORD_COUNT, [text, delim])
        raise
      end

      # 各行の項目の数
      def column_counts(text, delim)
        Util.sheet_parse(text, delim, true).map(&:length)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_COLUMN_COUNTS, [text, delim])
        raise
      end

      # 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID
      def check_columns(text, delim, expected)
        raise B.invalid(nil, '項目の数が負です', error_code: ErrorCodes::NEGATIVE_COLUMN_COUNT) if expected.negative?

        counts = column_counts(text, delim)
        return 0 if counts.empty?

        want = expected.zero? ? counts[0] : expected
        counts.each_with_index { |c, i| return i + 1 if c != want }
        0
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_CHECK_COLUMNS, [text, delim, expected])
        raise
      end

      # row 行目（1 始まり）・col 列目の項目。範囲の外は nil。row・col が 1 未満は !INVALID
      def get_cell(text, delim, row, col)
        raise B.invalid(nil, '行・列は 1 以上です', error_code: ErrorCodes::ROW_COL_TOO_SMALL) if row < 1 || col < 1

        recs = Util.sheet_parse(text, delim, true)
        return nil if row > recs.length || col > recs[row - 1].length

        recs[row - 1][col - 1]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SHEET_GET_CELL, [text, delim, row, col])
        raise
      end
    end
  end
end
