# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Dates
    # 日付モジュールの例外。{#kind} で原因の種類が分かる（Java の HikariKitDateException.Kind に対応）。
    #
    # kind は次のいずれか。
    # * :range   … 対応範囲の外
    # * :invalid … 存在しない日付・元号の期間外・不正な引数
    # * :parse   … 文字列を読み取れない
    class DateError < ArgumentError
      # 原因の種類（:range / :invalid / :parse）
      attr_reader :kind

      include ErrorCoded

      def initialize(kind, message, error_code: nil)
        super(message, error_code: error_code)
        @kind = kind
      end
    end
  end
end
