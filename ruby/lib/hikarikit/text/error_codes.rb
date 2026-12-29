# frozen_string_literal: true

module HikariKit
  module Text
    # 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 全銀フォーマットで使えない文字です
      CHAR_NOT_ZENGIN = 'HK-TEXT-0001'

      # 同じ種類の略語が 2 回あります
      DUPLICATE_ABBREVIATION = 'HK-TEXT-0002'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_ZENGIN_TO_ZENGIN = 'input,ext=|HK-TEXT-0001=0'
      LOOK_ZENGIN_TO_ZENGIN_BYTES = 'input,ext=|HK-TEXT-0001=0'
      LOOK_ZENGIN_ACCOUNT_NAME = 'input,ext=|HK-TEXT-0001=0 HK-TEXT-0002=0'
      private_constant(
        :LOOK_ZENGIN_TO_ZENGIN,
        :LOOK_ZENGIN_TO_ZENGIN_BYTES,
        :LOOK_ZENGIN_ACCOUNT_NAME
      )
    end
  end
end
