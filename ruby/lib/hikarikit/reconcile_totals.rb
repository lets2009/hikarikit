# frozen_string_literal: true

require 'digest'
require_relative 'reconcile_totals/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'migrate'
require_relative 'reconcile_totals/totals'

module HikariKit
  # 移行の照合モジュール（ハッシュ・合計・コントロールトータルの前後の突き合わせ）。移行・変換モジュール（Migrate）の部品を使う。
  # SHA-256 は Ruby 標準の digest を使う。
  module ReconcileTotals
  end
end
