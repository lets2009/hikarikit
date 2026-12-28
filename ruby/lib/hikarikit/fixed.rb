# frozen_string_literal: true

require_relative 'fixed/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'encoding'
require_relative 'fixed/width'
require_relative 'fixed/pad'
require_relative 'fixed/record'

module HikariKit
  # 固定長（拡充）: 項目の幅（CP932 のバイトで数える）・埋め・レコードの切り出しと組み立て。
  # 位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。依存: CharEncoding（CP932 の表）・Bizcore。
  # 項目の定義（spec）は 名前:位置:長さ:種類 を , でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が _ で始まる項目は読み飛ばす）。
  module Fixed
  end
end
