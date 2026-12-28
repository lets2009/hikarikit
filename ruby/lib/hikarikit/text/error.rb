# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Text
    # 文字モジュールの例外。{#index} で、変換できなかった文字の位置が分かる。
    class TextError < ArgumentError
      # 変換できなかった文字の位置（コードポイント単位・0 始まり）
      attr_reader :index

      include ErrorCoded

      def initialize(index, message, error_code: nil)
        super(message, error_code: error_code)
        @index = index
      end
    end
  end
end
