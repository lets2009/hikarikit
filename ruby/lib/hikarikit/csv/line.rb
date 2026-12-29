# frozen_string_literal: true

module HikariKit
  module Csv
    # 項目と 1 件（1 行）の読み書き。quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む
    module Line
      module_function

      # 項目を書く（区切り・"・CR・LF を含むときは " で囲み、中の " は 2 つにする）
      def quote_field(s, delim, mode)
        Util.quote(s, Util.delim(delim), mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_LINE_QUOTE_FIELD, [s, delim, mode])
        raise
      end

      # 表計算で式として実行されうる先頭（= + - @ タブ CR）の前に ' を付ける。allow_numbers なら -12.5 のような数はそのまま
      def neutralize_formula(s, allow_numbers)
        if !s.empty? && "=+-@\t\r".include?(s[0])
          return s if allow_numbers && Util.plain_number?(s)

          return "'#{s}"
        end
        s
      end

      # 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE
      def parse_record(text, delim)
        d = Util.delim(delim)
        recs = Util.parse_records(text, d)
        raise B.parse_error('1 件ではありません', error_code: ErrorCodes::NOT_ONE_RECORD) if recs.length != 1

        recs
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_LINE_PARSE_RECORD, [text, delim])
        raise
      end

      # 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）
      def format_record(table, delim, mode)
        d = Util.delim(delim)
        raise B.invalid(nil, '1 行ではありません', error_code: ErrorCodes::NOT_ONE_ROW) if table.length != 1

        table[0].map { |c| Util.quote(c, d, mode) }.join(d)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_LINE_FORMAT_RECORD, [table, delim, mode])
        raise
      end
    end
  end
end
