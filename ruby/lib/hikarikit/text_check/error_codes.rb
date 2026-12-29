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

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_KIND_IS_ZENKAKU_KANA = 'input,flags=|HK-TCHK-0001=1'
      LOOK_KIND_IS_HANKAKU_KANA = 'input,flags=|HK-TCHK-0001=1'
      LOOK_KIND_IS_HIRAGANA = 'input,flags=|HK-TCHK-0001=1'
      LOOK_KIND_IS_ALNUM = 'input,width=|HK-COM-0001=1'
      LOOK_KIND_IS_DIGITS = 'input,width=|HK-COM-0001=1'
      LOOK_KIND_JIS_LEVEL = 'char|HK-TCHK-0002=0'
      LOOK_KIND_IS_JIS_X0208 = 'input,max_level=,single_byte=|HK-TCHK-0003=1'
      LOOK_KIND_FIND_CONTROL = 'input,flags=|HK-TCHK-0001=1'
      LOOK_KIND_IS_POSTAL_CODE = 'input,style=|HK-COM-0001=1'
      LOOK_KIND_FORMAT_POSTAL_CODE = 'input,hyphen=|HK-TCHK-0004=0'
      LOOK_KIND_IS_KANA_NAME = 'input,kind=,sep=|HK-COM-0001=1.2'
      LOOK_CLEAN_TRIM = 'input,scope=,mode=|HK-COM-0001=1.2'
      LOOK_CLEAN_SQUEEZE_SPACES = 'input,scope=,keep=|HK-COM-0001=1.2'
      LOOK_CLEAN_NORMALIZE_NEWLINE = 'input,style=|HK-COM-0001=1'
      LOOK_CLEAN_REMOVE_CONTROL = 'input,flags=|HK-TCHK-0001=1'
      private_constant(
        :LOOK_KIND_IS_ZENKAKU_KANA,
        :LOOK_KIND_IS_HANKAKU_KANA,
        :LOOK_KIND_IS_HIRAGANA,
        :LOOK_KIND_IS_ALNUM,
        :LOOK_KIND_IS_DIGITS,
        :LOOK_KIND_JIS_LEVEL,
        :LOOK_KIND_IS_JIS_X0208,
        :LOOK_KIND_FIND_CONTROL,
        :LOOK_KIND_IS_POSTAL_CODE,
        :LOOK_KIND_FORMAT_POSTAL_CODE,
        :LOOK_KIND_IS_KANA_NAME,
        :LOOK_CLEAN_TRIM,
        :LOOK_CLEAN_SQUEEZE_SPACES,
        :LOOK_CLEAN_NORMALIZE_NEWLINE,
        :LOOK_CLEAN_REMOVE_CONTROL
      )
    end
  end
end
