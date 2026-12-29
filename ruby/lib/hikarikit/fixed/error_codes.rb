# frozen_string_literal: true

module HikariKit
  module Fixed
    # 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # CP932 に無い文字があります
      CHAR_NOT_IN_CP932 = 'HK-FIXED-0001'

      # 幅が小さすぎます
      BAD_WIDTH = 'HK-FIXED-0002'

      # 幅が大きすぎます
      WIDTH_TOO_LARGE = 'HK-FIXED-0003'

      # 埋め文字が 1 文字ではありません
      BAD_FILL_LENGTH = 'HK-FIXED-0004'

      # 埋め文字が CP932 に無い文字です
      FILL_NOT_IN_CP932 = 'HK-FIXED-0005'

      # 値が幅・項目の長さを超えています
      VALUE_TOO_LONG = 'HK-FIXED-0006'

      # 数の桁があふれます
      DIGITS_OVERFLOW = 'HK-FIXED-0007'

      # 負の数は書けません
      NEGATIVE_NOT_ALLOWED = 'HK-FIXED-0008'

      # 項目の定義が空です
      SPEC_EMPTY = 'HK-FIXED-0009'

      # 項目が多すぎます
      TOO_MANY_FIELDS = 'HK-FIXED-0010'

      # 項目の定義が不正です
      BAD_FIELD_DEFINITION = 'HK-FIXED-0011'

      # レコードが長すぎます
      RECORD_TOO_LONG = 'HK-FIXED-0012'

      # CP932 として読めません
      BAD_CP932_BYTES = 'HK-FIXED-0013'

      # 項目の中身が種類と合いません
      FIELD_KIND_MISMATCH = 'HK-FIXED-0014'

      # 数字の項目が数字ではありません
      NOT_A_NUMBER = 'HK-FIXED-0015'

      # レコードの長さが定義と違います
      RECORD_LENGTH_MISMATCH = 'HK-FIXED-0016'

      # 値が項目の種類に合いません
      VALUE_KIND_MISMATCH = 'HK-FIXED-0017'

      # 数字の項目の値が数字ではありません
      VALUE_NOT_A_NUMBER = 'HK-FIXED-0018'

      # 項目の名前が定義と合いません
      FIELD_NAME_MISMATCH = 'HK-FIXED-0019'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_WIDTH_BYTE_LENGTH = 'input,other=|HK-COM-0001=1 HK-FIXED-0001=0'
      LOOK_WIDTH_FITS = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1'
      LOOK_WIDTH_TRUNCATE = 'input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1'
      LOOK_PAD_LJUST = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2'
      LOOK_PAD_RJUST = 'input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2'
      LOOK_PAD_ZERO_PAD = 'n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0'
      LOOK_RECORD_RECORD_LENGTH = 'spec|HK-FIXED-0009=0 HK-FIXED-0011=0'
      LOOK_RECORD_SPLIT = 'line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0'
      LOOK_RECORD_SPLIT_HEX = 'data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0'
      LOOK_RECORD_JOIN_HEX = 'spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1'
      LOOK_RECORD_JOIN = 'spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1'
      private_constant(
        :LOOK_WIDTH_BYTE_LENGTH,
        :LOOK_WIDTH_FITS,
        :LOOK_WIDTH_TRUNCATE,
        :LOOK_PAD_LJUST,
        :LOOK_PAD_RJUST,
        :LOOK_PAD_ZERO_PAD,
        :LOOK_RECORD_RECORD_LENGTH,
        :LOOK_RECORD_SPLIT,
        :LOOK_RECORD_SPLIT_HEX,
        :LOOK_RECORD_JOIN_HEX,
        :LOOK_RECORD_JOIN
      )
    end
  end
end
