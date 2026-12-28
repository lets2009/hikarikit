# frozen_string_literal: true

require_relative '../error_coded'

module HikariKit
  module Doitsu
    # spec の書き方が不正・列が範囲外・比べる組が多すぎるとき（Java の HikariKitDoitsuException に対応。正解表の !INVALID）。
    class DoitsuError < ArgumentError
      include ErrorCoded
    end
  end
end
