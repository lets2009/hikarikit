# frozen_string_literal: true

module HikariKit
  module Nayose
    # 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # flags が 0〜255 の外です
      BAD_FLAGS = 'HK-NAYOSE-0001'
    end
  end
end
