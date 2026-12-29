# frozen_string_literal: true

module HikariKit
  module Nayose
    # 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # flags が 0〜255 の外です
      BAD_FLAGS = 'HK-NAYOSE-0001'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_NAYOSE_NORMALIZE_TEXT = 'input,flags=|HK-NAYOSE-0001=1'
      LOOK_NAYOSE_NORMALIZE_COMPANY = 'input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1'
      LOOK_NAYOSE_NORMALIZE_PERSON = 'input,flags=|HK-NAYOSE-0001=1'
      LOOK_NAYOSE_NORMALIZE_KANA = 'input,flags=|HK-NAYOSE-0001=1'
      LOOK_NAYOSE_NORMALIZE_ADDRESS = 'input,flags=|HK-NAYOSE-0001=1'
      private_constant(
        :LOOK_NAYOSE_NORMALIZE_TEXT,
        :LOOK_NAYOSE_NORMALIZE_COMPANY,
        :LOOK_NAYOSE_NORMALIZE_PERSON,
        :LOOK_NAYOSE_NORMALIZE_KANA,
        :LOOK_NAYOSE_NORMALIZE_ADDRESS
      )
    end
  end
end
