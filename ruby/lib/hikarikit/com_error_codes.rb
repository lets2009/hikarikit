# frozen_string_literal: true

module HikariKit
  # 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
  module ComErrorCodes
    # 区分の番号が表にありません
    BAD_ENUM = 'HK-COM-0001'

    # 存在しない日付です
    NO_SUCH_DATE = 'HK-COM-0002'

    # 64 ビットの最小値は使えません
    INT64_MIN = 'HK-COM-0005'
  end
end
