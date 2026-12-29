# frozen_string_literal: true

module HikariKit
  module Allocate
    # 按分・均等割り・値引きの配分・消費税の明細への戻し。金額は整数（円）
    module Split
      REMAINDER_MODES = 4

      module_function

      # total（0 以上）を重み w（0 以上・合計は正）で配る
      def split_abs(total, w, mode)
        s = w.sum
        n = w.length
        pos = (0...n).select { |i| w[i].positive? }
        if mode == 3
          shares = w.map { |x| B.round_div(total * x, s, 1) }
          shares[pos[-1]] += total - shares.sum
          raise B.range_error('調整した値が負になります', error_code: ErrorCodes::ADJUSTED_NEGATIVE) if shares[pos[-1]].negative?

          return shares
        end
        shares = w.map { |x| total * x / s }
        rem = total - shares.sum
        if mode.zero?
          order = pos.sort_by { |i| [-(total * w[i] % s), i] }
          order[0, rem].each { |i| shares[i] += 1 }
        elsif mode == 1
          shares[pos[0]] += rem
        else
          shares[pos[-1]] += rem
        end
        shares
      end

      def by_ratio_core(total, weights, mode)
        Util.check_enum(mode, REMAINDER_MODES)
        raise B.invalid(nil, '重みが不正です', error_code: ErrorCodes::WEIGHTS_INVALID) if weights.empty? || weights.any?(&:negative?) || weights.sum.zero?

        Util.amount_ok(total)
        raise B.range_error('重みの合計が範囲の外です', error_code: ErrorCodes::SUM_OUT_OF_RANGE) if weights.sum >= AMOUNT_LIMIT

        sh = split_abs(total.abs, weights, mode)
        total.negative? ? sh.map(&:-@) : sh
      end

      # total を重み（0 以上の整数の一覧）の比で配る。remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整
      def by_ratio(total, weights, remainder)
        Util.check_enum(remainder, REMAINDER_MODES)
        Util.check_longs([total])
        Util.check_longs(weights)
        Util.need_items(weights)
        by_ratio_core(total, weights, remainder)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SPLIT_BY_RATIO, [total, weights, remainder])
        raise
      end

      # total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる
      def equal(total, n, remainder)
        Util.check_enum(remainder, 4)
        Util.check_longs([total])
        raise B.invalid(nil, '人数が 1 未満です', error_code: ErrorCodes::PEOPLE_LESS_THAN_1) if n < 1

        Util.amount_ok(total)
        raise B.range_error('人数が多すぎます', error_code: ErrorCodes::PEOPLE_TOO_MANY) if n > 1000

        q, r = total.abs.divmod(n)
        out = [q] * n
        case remainder
        when 0 then r.times { |i| out[i] += 1 }
        when 1 then r.times { |i| out[n - 1 - i] += 1 }
        when 2 then out[0] += r
        else out[-1] += r
        end
        total.negative? ? out.map(&:-@) : out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SPLIT_EQUAL, [total, n, remainder])
        raise
      end

      # 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する
      def discount_shares(amounts, discount, remainder)
        Util.check_enum(remainder, REMAINDER_MODES)
        Util.check_longs(amounts)
        Util.check_longs([discount])
        raise B.invalid(nil, '明細・値引きが不正です', error_code: ErrorCodes::LINES_DISCOUNT_INVALID) if amounts.empty? || amounts.any?(&:negative?) || discount.negative? || discount > amounts.sum

        discount_shares_core(amounts.dup, discount, remainder)
      end

      # 明細ごとの値引きの配分。値引き後の金額を返す
      def discount(amounts, discount, remainder)
        Util.check_enum(remainder, REMAINDER_MODES)
        Util.check_longs(amounts)
        Util.check_longs([discount])
        Util.need_items(amounts)
        raise B.invalid(nil, '明細・値引きが不正です', error_code: ErrorCodes::LINES_DISCOUNT_INVALID) if amounts.empty? || amounts.any?(&:negative?) || discount.negative? || discount > amounts.sum
        return amounts.dup if discount.zero?

        Util.amount_ok(discount)
        raise B.range_error('明細の合計が範囲の外です', error_code: ErrorCodes::SUM_OUT_OF_RANGE) if amounts.sum >= AMOUNT_LIMIT

        sh = discount_shares_core(amounts.dup, discount, remainder)
        amounts.zip(sh).map { |a, s| a - s }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SPLIT_DISCOUNT, [amounts, discount, remainder])
        raise
      end

      # 税抜の合計に 1 回だけ消費税を計算し、その税を明細の税抜金額の比で配る。行は [税抜, 消費税, 税込]（文字列）
      def tax_to_lines(nets, rate, rounding, remainder)
        Util.check_enum(rounding, 4)
        Util.check_enum(remainder, REMAINDER_MODES)
        Util.check_longs(nets)
        Util.need_items(nets)
        raise B.invalid(nil, '明細・税率が不正です', error_code: ErrorCodes::LINES_TAX_INVALID) if nets.empty? || nets.any?(&:negative?) || rate.negative? || rate > 100

        total = nets.sum
        Util.amount_ok(total)
        tax = HikariKit::Money::Tax.tax_of_net(total, rate, HikariKit::Money::Rounding.of_code(rounding))
        sh = total.positive? ? by_ratio_core(tax, nets, remainder) : [0] * nets.length
        nets.zip(sh).map { |n, t| [n.to_s, t.to_s, (n + t).to_s] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_SPLIT_TAX_TO_LINES, [nets, rate, rounding, remainder])
        raise
      end

      def discount_shares_core(amounts, disc, mode)
        n = amounts.length
        total = amounts.sum
        return [0] * n if disc.zero? || total.zero?

        if mode == 3
          sh = amounts.map { |a| B.round_div(disc * a, total, 1) }
          carry = disc - sh.sum
          (n - 1).downto(0) do |i|
            v = sh[i] + carry
            sh[i] = [[v, 0].max, amounts[i]].min
            carry = v - sh[i]
          end
          return sh
        end
        sh = amounts.map { |a| disc * a / total }
        rem = disc - sh.sum
        if mode.zero?
          order = (0...n).select { |i| amounts[i].positive? }.sort_by { |i| [-(disc * amounts[i] % total), i] }
          order[0, rem].each { |i| sh[i] += 1 }
        else
          (mode == 1 ? (0...n).to_a : (n - 1).downto(0).to_a).each do |i|
            take = [rem, amounts[i] - sh[i]].min
            sh[i] += take
            rem -= take
          end
        end
        sh
      end
    end
  end
end
