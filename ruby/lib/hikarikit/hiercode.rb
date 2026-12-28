# frozen_string_literal: true

# 階層コード（段ごとの桁数で決まる 01-02-003 のようなコードの検証・分解・結合・親・祖先・並べ替え・親子の表との相互変換・次の枝番）。
#
# 仕様は ``docs/hierarchy.md``・``docs/hierarchy-design.md``。依存: ``hikarikit.tree``（親子の表の読み込み）。

require_relative 'hiercode/error_codes'
require_relative 'com_error_codes'
require_relative 'hiercode/code'

module HikariKit
  module Hiercode
    HierCode = CodeLib::HierCode
  end
end
