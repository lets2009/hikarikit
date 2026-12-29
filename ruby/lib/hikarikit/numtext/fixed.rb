# frozen_string_literal: true

module HikariKit
  module Numtext
    # 固定小数
    module Fixed
      module_function

      # 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE
      def rescale(value, from_scale, to_scale, rounding)
        Util.check_mode(rounding)
        B.check_long_arg(value)
        raise B.invalid(nil, '小数点以下の桁数が 0〜18 の外です', error_code: ErrorCodes::SCALE_OUT_OF_RANGE) if from_scale.negative? || from_scale > 18 || to_scale.negative? || to_scale > 18
        raise B.range_error('値が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if value.abs >= FIXED_LIMIT

        if to_scale >= from_scale
          v = value * (10**(to_scale - from_scale))
        else
          v = B.round_div(value, 10**(from_scale - to_scale), rounding)
        end
        raise B.range_error('結果が範囲の外です', error_code: ErrorCodes::VALUE_OUT_OF_RANGE) if v.abs >= FIXED_LIMIT

        v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FIXED_RESCALE, [value, from_scale, to_scale, rounding])
        raise
      end
    end
  end
end
