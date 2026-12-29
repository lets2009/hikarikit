# frozen_string_literal: true

module HikariKit
  module Money
    # 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
    #
    # 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は MoneyError。
    module Tax
      # 扱う金額の絶対値の上限（この値未満）
      LIMIT = 1_000_000_000_000_000

      # 明細 1 行（税率と金額）
      Line = Struct.new(:rate, :amount)

      # 税率ごとの合計。net は税抜、tax は消費税、gross は税込
      RateTotal = Struct.new(:rate, :net, :tax, :gross)

      module_function

      # numerator / denominator を端数処理して整数にする（denominator は正）
      def round(numerator, denominator, mode)
        int!(numerator)
        int!(denominator)
        raise MoneyError.new("割る数は正にしてください", error_code: ErrorCodes::DENOMINATOR_NOT_POSITIVE) if denominator <= 0
        # 64 ビットの最小値は符号を変えられない（多くの言語であふれる）。整数の引数は ±(2^63−1) まで（docs/boundary-rules.md の 3）
        raise MoneyError.new("範囲外です: #{numerator}", error_code: ComErrorCodes::INT64_MIN) if numerator < -((1 << 63) - 1)

        a = numerator.abs
        q, r = a.divmod(denominator)
        rest = denominator - r
        up =
          case mode
          when Rounding::DOWN then false
          when Rounding::UP then r > 0
          when Rounding::HALF_UP then r >= rest
          when Rounding::HALF_EVEN then r > rest || (r == rest && q.odd?)
          else raise MoneyError.new("端数処理の指定が不正です: #{mode.inspect}", error_code: ComErrorCodes::BAD_ENUM)
          end
        v = up ? q + 1 : q
        numerator < 0 ? -v : v
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_ROUND, [numerator, denominator, mode])
        raise
      end

      # 税抜金額の消費税（外税）。税込は net ＋ 戻り値
      def tax_of_net(net, rate, mode)
        check_amount(net)
        check_rate(rate)
        round(net * rate, 100, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_TAX_OF_NET, [net, rate, mode])
        raise
      end

      # 税抜 → 税込
      def gross_of_net(net, rate, mode)
        net + tax_of_net(net, rate, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_GROSS_OF_NET, [net, rate, mode])
        raise
      end

      # 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
      def tax_in_gross(gross, rate, mode)
        check_amount(gross)
        check_rate(rate)
        round(gross * rate, 100 + rate, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_TAX_IN_GROSS, [gross, rate, mode])
        raise
      end

      # 税込 → 税抜
      def net_of_gross(gross, rate, mode)
        gross - tax_in_gross(gross, rate, mode)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_NET_OF_GROSS, [gross, rate, mode])
        raise
      end

      # インボイス（適格請求書）の消費税。明細（Line の配列）の金額を税率ごとに合計してから、
      # 税率ごとに 1 回だけ端数処理する。inclusive が true なら明細の金額は税込、false なら税抜。
      # 税率の大きい順の RateTotal の配列を返す（10% → 8% → …）。
      def invoice(lines, inclusive, mode)
        totals = Hash.new(0)
        lines.each do |l|
          check_amount(l.amount)
          check_rate(l.rate)
          totals[l.rate] += l.amount
        end
        totals.keys.sort.reverse.map do |rate|
          t = totals[rate]
          if inclusive
            tax = tax_in_gross(t, rate, mode)
            RateTotal.new(rate, t - tax, tax, t)
          else
            tax = tax_of_net(t, rate, mode)
            RateTotal.new(rate, t, tax, t + tax)
          end
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TAX_INVOICE, [lines, inclusive, mode])
        raise
      end

      def int!(v)
        raise MoneyError, "整数で指定してください: #{v.inspect}" unless v.is_a?(Integer)
      end

      def check_amount(a)
        int!(a)
        raise MoneyError.new("金額が範囲外です（絶対値 1,000 兆円未満）", error_code: ErrorCodes::AMOUNT_OUT_OF_RANGE) if a <= -LIMIT || a >= LIMIT
      end

      def check_rate(rate)
        int!(rate)
        raise MoneyError.new("税率が範囲外です（0〜100）", error_code: ErrorCodes::RATE_OUT_OF_RANGE) if rate < 0 || rate > 100
      end
    end
  end
end
