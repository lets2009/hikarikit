# frozen_string_literal: true

module HikariKit
  module ReconcileTotals
    # 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 空のセルがあります
      BLANK_NUMBER = 'HK-RECON-0001'

      # コントロールトータルの指定が不正です
      BAD_CONTROL_SPEC = 'HK-RECON-0002'

      # 行の列数が多すぎます
      ROW_TOO_WIDE = 'HK-RECON-0003'

      # コントロールトータルの列が数字ではありません
      BAD_TOTAL_COLUMN = 'HK-RECON-0004'

      # 区間の行数が 1 未満です
      BAD_BLOCK_SIZE = 'HK-RECON-0005'

      # 区間の行数が多すぎます
      BLOCK_SIZE_TOO_LARGE = 'HK-RECON-0006'
    end
  end
end
