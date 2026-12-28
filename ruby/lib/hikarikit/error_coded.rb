# frozen_string_literal: true

module HikariKit
  # エラー番号（HK-CSV-0001 など。一覧は docs/error-codes.md）を持つ例外の部品。
  # 番号は {#error_code} で取れる（無ければ nil）。番号があるときは、文面の先頭にも `[HK-CSV-0001] ` と付く。
  # 番号なしの作り方（`raise LawError, '文'`）もそのまま使える。
  module ErrorCoded
    # 文面の先頭に番号を付ける（番号が無ければそのまま）
    def self.tag(message, error_code)
      error_code.nil? ? message : "[#{error_code}] #{message}"
    end

    # エラー番号。無ければ nil
    attr_reader :error_code

    def initialize(message = nil, error_code: nil)
      super(ErrorCoded.tag(message, error_code))
      @error_code = error_code
    end
  end
end
