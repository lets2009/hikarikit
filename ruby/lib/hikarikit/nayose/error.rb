# frozen_string_literal: true

module HikariKit
  module Nayose
    # flags が 0〜255 の外、corp_mode が 0〜2 の外のとき
    # （Java の HikariKitNayoseException に対応）。
    class NayoseError < ArgumentError
    end
  end
end
