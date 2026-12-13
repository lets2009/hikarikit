# frozen_string_literal: true

require 'date'

module HikariKit
  module Dates
    # 元号。
    class Era
      # 元号名（"令和"）
      attr_reader :kanji
      # 英字（"R"）
      attr_reader :letter
      # 元号の始まりの日
      attr_reader :start

      def initialize(kanji, letter, start)
        @kanji = kanji
        @letter = letter
        @start = start
        @code = nil
        freeze
      end

      # 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）
      MEIJI = new('明治', 'M', Date.new(1868, 1, 25, Date::GREGORIAN))
      TAISHO = new('大正', 'T', Date.new(1912, 7, 30, Date::GREGORIAN))
      SHOWA = new('昭和', 'S', Date.new(1926, 12, 25, Date::GREGORIAN))
      HEISEI = new('平成', 'H', Date.new(1989, 1, 8, Date::GREGORIAN))
      REIWA = new('令和', 'R', Date.new(2019, 5, 1, Date::GREGORIAN))

      # 古い順の全元号
      VALUES = [MEIJI, TAISHO, SHOWA, HEISEI, REIWA].freeze

      # 古い順の全元号を返す
      def self.values
        VALUES
      end

      # C 版の元号番号（明治=1 … 令和=5）
      def code
        VALUES.index(self) + 1
      end

      def to_s
        @kanji
      end
    end
  end
end
