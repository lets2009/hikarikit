# frozen_string_literal: true

module HikariKit
  module Delta
    # 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 比べる列がキーの列と重なっています
      COLS_OVERLAP_KEY = 'HK-DELTA-0001'

      # 同じキーの行があります
      DUPLICATE_KEY = 'HK-DELTA-0002'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_DIFF_DIFF = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_ADDED = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_DELETED = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_CHANGED_ROWS = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_SUMMARY = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_CHANGED_COLUMNS = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      LOOK_DIFF_IS_SAME = 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2'
      private_constant(
        :LOOK_DIFF_DIFF,
        :LOOK_DIFF_ADDED,
        :LOOK_DIFF_DELETED,
        :LOOK_DIFF_CHANGED_ROWS,
        :LOOK_DIFF_SUMMARY,
        :LOOK_DIFF_CHANGED_COLUMNS,
        :LOOK_DIFF_IS_SAME
      )
    end
  end
end
