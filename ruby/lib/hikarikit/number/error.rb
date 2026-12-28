# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Number
    # 検査用数字を計算できない入力（桁数違い・数字以外を含む など）
    class NumberError < ArgumentError
      include ErrorCoded
    end
  end
end
