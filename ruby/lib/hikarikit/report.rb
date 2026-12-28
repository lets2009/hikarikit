# frozen_string_literal: true

# 帳票・出力（キーが変わる所の小計・合計・累計・改ページ・ページ繰越・同じ項目の空白化・表示幅・幅そろえ・金額の表示）。
#
# 仕様は ``docs/report.md``・``docs/report-design.md``。並べ替えはしない（隣り合う行の比べ方）。依存: ``hikarikit.stats``（小数の部品）。

require_relative 'report/error_codes'
require_relative 'com_error_codes'
require_relative 'report/report'

module HikariKit
  module Report
    Break = ReportLib::Break
    Format = ReportLib::Format
    Page = ReportLib::Page
  end
end
