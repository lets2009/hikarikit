# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Bizcore
    # 拡充の新しいモジュールの例外。kind は :range / :invalid / :parse / :protocol、where は場所（無ければ nil。nil と空文字を区別する）。
    # 実行役は !種類（場所があれば !INVALID@場所）と書く。日付の部品の例外（Dates::DateError）も kind を持つので同じ扱い。
    class Error < ArgumentError
      attr_reader :kind, :where

      include ErrorCoded

      def initialize(kind, message = nil, where = nil, error_code: nil)
        super(message || kind.to_s.upcase, error_code: error_code)
        @kind = kind
        @where = where
      end

      # 実行役の書き方（!RANGE・!INVALID@spec など）
      def code
        "!#{kind.to_s.upcase}#{where.nil? ? '' : "@#{where}"}"
      end
    end

    module_function

    # 範囲の外。場所は付けない（場所 @ は !INVALID だけ。docs/boundary-rules.md §1.2）
    def range_error(message = '範囲の外です', error_code: nil)
      Error.new(:range, message, error_code: error_code)
    end

    def invalid(where = nil, message = '不正な値です', error_code: nil)
      Error.new(:invalid, message + (where.nil? || where.empty? ? '' : "（#{where}）"), where, error_code: error_code)
    end

    def parse_error(message = '読み取れません', where = nil, error_code: nil)
      Error.new(:parse, message, where, error_code: error_code)
    end

    # 表の引数の行の列の数が決まった形と違う（実行役では !PROTOCOL）
    def shape_error(message = '表の列の数が違います')
      Error.new(:protocol, message)
    end
  end
end
