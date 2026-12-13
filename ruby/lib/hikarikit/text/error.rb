# frozen_string_literal: true

module HikariKit
  module Text
    # 文字モジュールの例外。{#index} で、変換できなかった文字の位置が分かる。
    class TextError < ArgumentError
      # 変換できなかった文字の位置（コードポイント単位・0 始まり）
      attr_reader :index

      def initialize(index, message)
        super(message)
        @index = index
      end
    end
  end
end
