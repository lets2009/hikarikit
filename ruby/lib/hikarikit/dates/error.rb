# frozen_string_literal: true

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

      def initialize(kind, message)
        super(message)
        @kind = kind
      end
    end
  end
end
