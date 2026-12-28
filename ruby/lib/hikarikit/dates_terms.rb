# frozen_string_literal: true

require_relative 'dates_terms/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'dates_calc'
require_relative 'dates_calendar'
require_relative 'dates_terms/util'
require_relative 'dates_terms/terms'
require_relative 'dates_terms/contract'
require_relative 'dates_terms/prorate'
require_relative 'dates_terms/recur'

module HikariKit
  # 締め・支払い・契約モジュール：締め日と月度・支払日・手形のサイト・契約の満了日と更新・通知の期限・日割り・繰り返しの予定。
  # 共通部品（Bizcore）・日付の計算（DatesCalc）・会社のカレンダー（DatesCalendar）に依存する。
  # 仕様は docs/dates-terms.md・docs/dates-terms-design.md。
  module DatesTerms
  end
end
