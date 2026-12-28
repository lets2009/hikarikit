# frozen_string_literal: true

module HikariKit
  module TextCheck
    # 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # flags の値が範囲の外です
      BAD_FLAGS = 'HK-TCHK-0001'

      # 1 文字ではありません
      NOT_ONE_CHAR = 'HK-TCHK-0002'

      # 水準が 1・2 以外です
      BAD_LEVEL = 'HK-TCHK-0003'

      # 郵便番号の形ではありません
      BAD_POSTAL_FORMAT = 'HK-TCHK-0004'
    end
  end
end
