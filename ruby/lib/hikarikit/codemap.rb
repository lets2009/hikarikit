# frozen_string_literal: true

require_relative 'codemap/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'migrate'
require_relative 'codemap/code_map'

module HikariKit
  # コード変換表モジュール（旧コード→新コードの変換と変換表の検査）。移行・変換モジュール（Migrate）の部品を使う。
  module Codemap
  end
end
