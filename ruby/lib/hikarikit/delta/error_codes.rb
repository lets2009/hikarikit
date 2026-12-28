# frozen_string_literal: true

module HikariKit
  module Delta
    # 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 比べる列がキーの列と重なっています
      COLS_OVERLAP_KEY = 'HK-DELTA-0001'

      # 同じキーの行があります
      DUPLICATE_KEY = 'HK-DELTA-0002'
    end
  end
end
