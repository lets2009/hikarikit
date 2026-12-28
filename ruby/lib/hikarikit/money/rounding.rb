# frozen_string_literal: true

module HikariKit
  module Money
    # 端数処理の方法。シンボルで指定する。番号（code）は C 版・COBOL 版などと同じ。
    #
    # * :down      … 切り捨て（0 に近いほうへ。-1.5 → -1）
    # * :half_up   … 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2）
    # * :up        … 切り上げ（0 から遠いほうへ。-1.2 → -2）
    # * :half_even … 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4）
    module Rounding
      DOWN = :down
      HALF_UP = :half_up
      UP = :up
      HALF_EVEN = :half_even

      # 番号の順（番号 = 添字）
      ALL = [DOWN, HALF_UP, UP, HALF_EVEN].freeze

      module_function

      # 端数処理の番号（0〜3）
      def code(mode)
        ALL.index(mode) || raise(MoneyError, "端数処理の指定が不正です: #{mode.inspect}")
      end

      # 番号から端数処理を得る。範囲外は MoneyError
      def of_code(code)
        unless code.is_a?(Integer) && code >= 0 && code < ALL.size
          raise MoneyError.new("端数処理の番号が不正です: #{code.inspect}", error_code: ComErrorCodes::BAD_ENUM)
        end

        ALL[code]
      end
    end
  end
end
