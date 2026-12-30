# frozen_string_literal: true

require_relative 'validate/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'dates_calc'
require_relative 'dates_text'
require_relative 'migrate'
require_relative 'number'
require_relative 'validate/value'
require_relative 'validate/rules'
require_relative 'validate/table'

module HikariKit
  # 値の検査（クレンジング）モジュール: 値の形・検査の定義による表の検査・重複・参照・列の間・合計の照合。
  # 依存: Migrate（数のゆれの読み取りなどの部品）・DatesText・DatesCalc・既存の Number。仕様は 説明書_入力の検査モジュール.md。
  module Validate
  end
end
