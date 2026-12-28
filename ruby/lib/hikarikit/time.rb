# frozen_string_literal: true

require_relative 'time/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'dates_calc'
require_relative 'time/text_util'
require_relative 'time/clock'
require_relative 'time/date_time'
require_relative 'time/duration'

module HikariKit
  # 時刻モジュール：時刻（HH:MM。00:00〜47:59）の読み書き・時間（分）の換算・日時の足し引き。
  # 共通部品（Bizcore）と日付の計算（DatesCalc）に依存する。仕様は docs/time.md・docs/time-design.md。
  #
  # 名前は Ruby の標準の ::Time と紛れないよう、モジュール名を TimeCalc にしてある（関数 id は time.*）。
  module TimeCalc
  end
end
