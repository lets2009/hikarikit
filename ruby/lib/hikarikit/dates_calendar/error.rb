# frozen_string_literal: true

module HikariKit
  module DatesCalendar
    # カレンダーの定義の誤り。where に場所（yearly:2 や weekly など）が入る（無ければ nil）。
    # 実行役の取り決めでは !INVALID@yearly:2 と書く。
    class CalendarError < HikariKit::DatesCalc::DateError
      # 誤りの場所（名前か 名前:何番目）。無ければ nil
      attr_reader :where

      def initialize(kind, message, where = nil)
        super(kind, message)
        @where = where
      end

      # INVALID の誤りを場所つきで作る
      def self.invalid_at(where = nil, message = 'カレンダーの定義が不正です')
        new(:invalid, message + (where.nil? || where.empty? ? '' : "（#{where}）"), where)
      end
    end
  end
end
