# frozen_string_literal: true

module HikariKit
  module Validate
    # 入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # マスクの指定が不正です
      BAD_MASK = 'HK-VALID-0001'

      # DECIMAL の桁数の指定が不正です
      BAD_DECIMAL_SPEC = 'HK-VALID-0002'

      # 文字の種類の指定が不正です
      BAD_CHARSET_CLASSES = 'HK-VALID-0003'

      # 検査の種類がありません
      UNKNOWN_RULE = 'HK-VALID-0004'

      # 検査の引数が不正です
      BAD_RULE_PARAM = 'HK-VALID-0005'

      # 規則の行が多すぎます
      TOO_MANY_RULES = 'HK-VALID-0006'

      # 規則の行の形が不正です
      BAD_RULE_ROW = 'HK-VALID-0007'

      # キーの列の指定が不正です
      BAD_KEY_COLUMNS = 'HK-VALID-0008'

      # キーの列の数が合いません
      KEY_COLUMN_COUNT_MISMATCH = 'HK-VALID-0009'

      # 誤りの一覧の番号が数字ではありません
      BAD_ERROR_LIST = 'HK-VALID-0010'

      # 合計の突き合わせの列の指定が不正です
      BAD_SUM_COLUMN = 'HK-VALID-0011'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_VALUE_IS_DECIMAL = 'text,precision=,scale=|HK-VALID-0002=1.2'
      LOOK_VALUE_IS_DATE = 'text,mode=|HK-COM-0001=1'
      LOOK_VALUE_IS_TIME = 'text,mode=|HK-COM-0001=1'
      LOOK_VALUE_IS_POSTAL = 'text,mode=|HK-COM-0001=1'
      LOOK_VALUE_IS_EMAIL = 'text,mode=|HK-COM-0001=1'
      LOOK_VALUE_IS_CHARSET = 'text,classes=|HK-VALID-0003=1'
      LOOK_VALUE_MATCHES_MASK = 'text,mask|HK-VALID-0001=1'
      LOOK_VALUE_COMPARE_DECIMAL = 'a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1'
      LOOK_RULE_CHECK_VALUE = 'text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2'
      LOOK_RULE_CHECK_RULES = 'rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0'
      LOOK_TABLE_CHECK = 'table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1'
      LOOK_TABLE_SUMMARY = 'errors|HK-VALID-0010=0'
      LOOK_TABLE_FIND_DUPLICATES = 'table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1'
      LOOK_TABLE_CHECK_REF = 'table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3'
      LOOK_TABLE_CHECK_ROWS = 'table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1'
      LOOK_TABLE_CHECK_SUM = 'detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2'
      private_constant(
        :LOOK_VALUE_IS_DECIMAL,
        :LOOK_VALUE_IS_DATE,
        :LOOK_VALUE_IS_TIME,
        :LOOK_VALUE_IS_POSTAL,
        :LOOK_VALUE_IS_EMAIL,
        :LOOK_VALUE_IS_CHARSET,
        :LOOK_VALUE_MATCHES_MASK,
        :LOOK_VALUE_COMPARE_DECIMAL,
        :LOOK_RULE_CHECK_VALUE,
        :LOOK_RULE_CHECK_RULES,
        :LOOK_TABLE_CHECK,
        :LOOK_TABLE_SUMMARY,
        :LOOK_TABLE_FIND_DUPLICATES,
        :LOOK_TABLE_CHECK_REF,
        :LOOK_TABLE_CHECK_ROWS,
        :LOOK_TABLE_CHECK_SUM
      )
    end
  end
end
