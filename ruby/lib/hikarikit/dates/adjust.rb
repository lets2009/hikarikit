# frozen_string_literal: true

module HikariKit
  module Dates
    # 休みの日を営業日に寄せる方法（シンボルで表す）。
    module Adjust
      # 寄せない
      NONE = :none
      # 翌営業日
      FOLLOWING = :following
      # 前営業日
      PRECEDING = :preceding
      # 翌営業日。ただし月をまたぐなら前営業日
      MODIFIED_FOLLOWING = :modified_following
      # 前営業日。ただし月をまたぐなら翌営業日
      MODIFIED_PRECEDING = :modified_preceding

      # 番号（0〜4）の順
      VALUES = [NONE, FOLLOWING, PRECEDING, MODIFIED_FOLLOWING, MODIFIED_PRECEDING].freeze

      # C 版などの番号（0〜4）から。範囲外は DateError（:invalid）
      def self.of_code(code)
        unless code.is_a?(Integer) && code >= 0 && code < VALUES.length
          raise DateError.new(:invalid, "寄せ方の番号が不正です: #{code}", error_code: ComErrorCodes::BAD_ENUM)
        end

        VALUES[code]
      end
    end
  end
end
