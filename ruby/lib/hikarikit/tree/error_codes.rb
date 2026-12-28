# frozen_string_literal: true

module HikariKit
  module Tree
    # 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 行の形が不正です
      BAD_ROW = 'HK-TREE-0001'

      # id の重複か循環があります
      DUP_OR_CYCLE = 'HK-TREE-0002'

      # 表に無い id です
      UNKNOWN_ID = 'HK-TREE-0003'

      # 番号が長すぎます
      OUTLINE_TOO_LONG = 'HK-TREE-0004'
    end
  end
end
