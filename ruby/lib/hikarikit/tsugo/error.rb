# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Tsugo
    # spec の書き方が不正・列が範囲外・金額が範囲外のとき（Java の HikariKitTsugoException に対応。正解表の !INVALID）。
    class TsugoError < ArgumentError
      include ErrorCoded
    end
  end
end
