# frozen_string_literal: true

require_relative 'delta/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'migrate'
require_relative 'delta/diff'

module HikariKit
  # 差分抽出モジュール（キーで突き合わせた前後の表の差分）。移行・変換モジュール（Migrate）の部品を使う。
  module Delta
  end
end
