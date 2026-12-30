# frozen_string_literal: true

require_relative 'nayose/error_codes'
require_relative 'com_error_codes'
require_relative 'nayose/error'
require_relative 'nayose/tables'
require_relative 'nayose/normalizer'

module HikariKit
  # 名寄せモジュール（第 1 段：ゆれをそろえる正規化）。手順は ../../../説明書_名寄せモジュール.md。
  #
  #   HikariKit::Nayose.normalize_text('ＡＢＣ㈱', HikariKit::Nayose::STANDARD)
  #   HikariKit::Nayose.normalize_company('(株)サンプル', HikariKit::Nayose::STANDARD, HikariKit::Nayose::CORP_REMOVE)
  module Nayose
  end
end
