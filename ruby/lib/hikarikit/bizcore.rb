# frozen_string_literal: true

require_relative 'bizcore/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore/error'
require_relative 'bizcore/num'
require_relative 'bizcore/decimal'
require_relative 'bizcore/spec'
require_relative 'bizcore/table'
require_relative 'bizcore/scaled'

module HikariKit
  # 拡充の新しいモジュールが共有する部品（端数処理・muldiv・小数・spec・表・エラー）。内部用。
  #
  # 端数処理・途中が 64 ビットを超える掛け算と割り算（muldiv）・小数の文字列の読み書き・spec（名前=値;…）の読み取り・
  # 表の形の確かめを、すべてここの部品で行う（言語ごとに答えがずれないように。docs/boundary-rules.md §3.3a・docs/porting-guide-4.md）。
  # 浮動小数点は使わない。Ruby の Integer は任意の長さなので、多倍長の部品も別に持たない。
  module Bizcore
  end
end
