# frozen_string_literal: true

module HikariKit
  module Stats
    # 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 分位の位置が正しくありません
      BAD_QUANTILE_POSITION = 'HK-STATS-0001'

      # 2 つの一覧の件数が違います
      COUNT_MISMATCH = 'HK-STATS-0002'

      # 重みが負です
      NEGATIVE_WEIGHT = 'HK-STATS-0003'
    end
  end
end
