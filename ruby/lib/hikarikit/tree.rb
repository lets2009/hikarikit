# frozen_string_literal: true

# 親子の表（診断・循環・根・子・子孫・祖先・パス・深さ・葉・最小共通祖先・深さ優先の番号づけ・下から積み上げ）。
#
# 仕様は ``docs/hierarchy.md``・``docs/hierarchy-design.md``。再帰は使わない（深い階層でも落ちない）。依存: ``hikarikit.stats``（小数の部品）。

require_relative 'tree/error_codes'
require_relative 'com_error_codes'
require_relative 'tree/tree'

module HikariKit
  module Tree
    Tree = TreeLib::Tree
  end
end
