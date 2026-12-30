# frozen_string_literal: true

require_relative 'doitsu/error_codes'
require_relative 'com_error_codes'
require_relative 'nayose'
require_relative 'doitsu/error'
require_relative 'doitsu/doitsu'

module HikariKit
  # 同一判定モジュール（名寄せの第 3 段）。2 件の似ている度合いの点数・表の中の「同じ」の束ね。仕様は ../../../説明書_同一判定モジュール.md。
  # 名寄せモジュールに依存する。浮動小数点は使わない。
  #
  #   spec = 'fields=2:company:50,3:kana:20,4:phone:20,6:address:10;threshold=80;block=2:company:2,4:phone:4'
  #   HikariKit::Doitsu::Cluster.group(master, spec).each { |r| p r.to_list }
  #   HikariKit::Doitsu::Cluster.pairs(master, spec)                       # 人が確認する一覧
  #   HikariKit::Doitsu::Score.pair(master[0], master[1], 'fields=2:company:50,4:phone:50').to_s   # => "100|2:100,4:100"
  module Doitsu
  end
end
