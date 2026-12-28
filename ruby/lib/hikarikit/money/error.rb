# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Money
    # 範囲外の金額・不正な税率や端数処理の指定（Java の HikariKitMoneyException に対応）。
    class MoneyError < ArgumentError
      include ErrorCoded
    end
  end
end
