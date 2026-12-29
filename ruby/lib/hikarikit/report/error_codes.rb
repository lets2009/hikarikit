# frozen_string_literal: true

module HikariKit
  module Report
    # 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 列番号の指定が不正です
      BAD_COLUMN_LIST = 'HK-REPORT-0001'

      # 行の列数がそろっていません
      RAGGED_ROWS = 'HK-REPORT-0002'

      # 列がありません
      NO_COLUMNS = 'HK-REPORT-0003'

      # 列番号が列数を超えています
      COLUMN_OUT_OF_TABLE = 'HK-REPORT-0004'

      # キーが多すぎます
      TOO_MANY_KEYS = 'HK-REPORT-0005'

      # 見出しの列の指定が不正です
      BAD_LABEL_COLUMN = 'HK-REPORT-0006'

      # キーの列は合計できません
      SUM_KEY_OVERLAP = 'HK-REPORT-0007'

      # 合計の列は 1 つです
      BAD_SUM_COUNT = 'HK-REPORT-0008'

      # キーの数より大きい段の見出しです
      BAD_LEVEL_LABEL = 'HK-REPORT-0009'

      # 行の種類が不正です
      BAD_ROW_KIND = 'HK-REPORT-0010'

      # 見出しの行数が多すぎます
      HEAD_TOO_LARGE = 'HK-REPORT-0011'

      # 1 ページの行数が 1 未満です
      PER_PAGE_TOO_SMALL = 'HK-REPORT-0012'

      # 1 ページの行数が多すぎます
      PER_PAGE_TOO_LARGE = 'HK-REPORT-0013'

      # 件数が違います
      COUNT_MISMATCH = 'HK-REPORT-0014'

      # ページ番号の並びが不正です
      BAD_PAGE_NUMBERS = 'HK-REPORT-0015'

      # 制御文字は幅を決められません
      CONTROL_CHAR = 'HK-REPORT-0016'

      # 幅の指定が範囲の外です
      BAD_WIDTH = 'HK-REPORT-0017'

      # 幅に入りません
      TEXT_TOO_WIDE = 'HK-REPORT-0018'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_BREAK_INSERT_TOTALS = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1'
      LOOK_BREAK_BREAK_LEVELS = 'table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1'
      LOOK_BREAK_RUNNING_TOTAL = 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1'
      LOOK_PAGE_BREAKS = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1'
      LOOK_PAGE_NUMBERS = 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1'
      LOOK_PAGE_CARRY = 'amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1'
      LOOK_FORMAT_BLANK_REPEATS = 'table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0'
      LOOK_FORMAT_DISPLAY_WIDTH = 'text|HK-REPORT-0016=0'
      LOOK_FORMAT_FIT = 'text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1'
      LOOK_FORMAT_AMOUNT = 'value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1'
      private_constant(
        :LOOK_BREAK_INSERT_TOTALS,
        :LOOK_BREAK_BREAK_LEVELS,
        :LOOK_BREAK_RUNNING_TOTAL,
        :LOOK_PAGE_BREAKS,
        :LOOK_PAGE_NUMBERS,
        :LOOK_PAGE_CARRY,
        :LOOK_FORMAT_BLANK_REPEATS,
        :LOOK_FORMAT_DISPLAY_WIDTH,
        :LOOK_FORMAT_FIT,
        :LOOK_FORMAT_AMOUNT
      )
    end
  end
end
