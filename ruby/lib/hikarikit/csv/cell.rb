# frozen_string_literal: true

module HikariKit
  module Csv
    # Excel の列名（A〜XFD）・セル番地（B2・$B$2）・範囲（A1:C3）
    module Cell
      module_function

      def col_num(letters)
        v = 0
        letters.each_char do |c|
          v = v * 26 + (c.upcase.ord - 64)
          raise B.range_error('列が XFD を超えています', error_code: ErrorCodes::COLUMN_BEYOND_XFD) if v > MAX_COL
        end
        v
      end

      def letters?(s)
        !s.empty? && s.match?(/\A[A-Za-z]+\z/)
      end

      def col_name(n)
        raise B.invalid(nil, '列番号は 1 以上です', error_code: ErrorCodes::COLUMN_NUMBER_TOO_SMALL) if n < 1
        raise B.range_error('列番号が 16384 を超えています', error_code: ErrorCodes::COLUMN_BEYOND_XFD) if n > MAX_COL

        out = []
        while n.positive?
          n, r = (n - 1).divmod(26)
          out << (65 + r).chr
        end
        out.reverse.join
      end

      def parse_ref_pair(s)
        i = 0
        i = 1 if s[0] == '$'
        j = i
        j += 1 while j < s.length && s[j].match?(/\A[A-Za-z]\z/)
        letters = s[i...j]
        raise B.invalid(nil, '列の英字がありません', error_code: ErrorCodes::BAD_COLUMN_NAME) if letters.empty?

        j += 1 if s[j] == '$'
        digits = s[j..]
        raise B.invalid(nil, '行番号が不正です', error_code: ErrorCodes::BAD_ROW_NUMBER) if digits.empty? || !digits.match?(/\A[0-9]+\z/) || digits[0] == '0'

        col = col_num(letters)
        raise B.range_error('行が 1048576 を超えています', error_code: ErrorCodes::ROW_BEYOND_LIMIT) if digits.length > 7 || digits.to_i > MAX_ROW

        [col, digits.to_i]
      end

      # 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外は !INVALID・XFD を超えると !RANGE
      def column_to_number(letters)
        raise B.invalid(nil, '列名ではありません', error_code: ErrorCodes::BAD_COLUMN_NAME) unless letters?(letters)

        col_num(letters)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CELL_COLUMN_TO_NUMBER, [letters])
        raise
      end

      # 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE
      def number_to_column(n)
        col_name(n)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CELL_NUMBER_TO_COLUMN, [n])
        raise
      end

      # セル番地（B2・$B$2・$B2・B$2）→ [列番号, 行番号]
      def parse_ref(ref)
        parse_ref_pair(ref)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CELL_PARSE_REF, [ref])
        raise
      end

      # 列番号・行番号 → セル番地。absolute 0 B2・1 $B$2・2 $B2・3 B$2
      def format_ref(col, row, absolute)
        raise B.invalid(nil, '絶対参照の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2, 3].include?(absolute)

        name = col_name(col)
        raise B.invalid(nil, '行番号は 1 以上です', error_code: ErrorCodes::BAD_ROW_NUMBER) if row < 1
        raise B.range_error('行が 1048576 を超えています', error_code: ErrorCodes::ROW_BEYOND_LIMIT) if row > MAX_ROW

        ca = [1, 2].include?(absolute) ? '$' : ''
        ra = [1, 3].include?(absolute) ? '$' : ''
        "#{ca}#{name}#{ra}#{row}"
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CELL_FORMAT_REF, [col, row, absolute])
        raise
      end

      # 範囲（A1:C3・1 つのセルも可）→ [左の列, 上の行, 右の列, 下の行]
      def parse_range(ref)
        raise B.invalid(nil, '範囲の書き方が不正です', error_code: ErrorCodes::BAD_RANGE) if ref.count(':') > 1

        if ref.include?(':')
          a, b = ref.split(':', -1)
        else
          a = b = ref
        end
        c1, r1 = parse_ref_pair(a)
        c2, r2 = parse_ref_pair(b)
        [[c1, c2].min, [r1, r2].min, [c1, c2].max, [r1, r2].max]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CELL_PARSE_RANGE, [ref])
        raise
      end
    end
  end
end
