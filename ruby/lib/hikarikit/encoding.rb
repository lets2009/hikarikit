# frozen_string_literal: true

require_relative 'encoding/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'encoding/cp932_table'
require_relative 'encoding/codec'
require_relative 'encoding/api'

module HikariKit
  # 文字コードの変換（拡充）: UTF-8・UTF-16・BOM・CP932・EBCDIC（日本語）・利用者の表・外字の置き換え表。
  #
  # CP932・EBCDIC の表は encoding/cp932_data.rb・ebcdic_data.rb（tools/embed_encoding.py の生成物）。実行時に data/ は読まない。
  # Ruby 標準の ::Encoding と紛れないよう、モジュール名を CharEncoding にしてある（関数 id は encoding.*）。
  # バイト列は ASCII-8BIT（バイナリ）の String、位置は文字（コードポイント）かバイトの 0 始まり。
  module CharEncoding
  end
end
