# frozen_string_literal: true

module HikariKit
  module Allocate
    # 加重平均の単価・在庫単価（移動平均法・総平均法）。根拠: 法人税法施行令 第 28 条。数量は小数点以下 3 桁まで
    module Average
      QTY_SCALE = 3

      module_function

      def qty(cell)
        q, s = Util.parse_dec(cell)
        raise B.invalid(nil, '数量は小数点以下 3 桁までです', error_code: ErrorCodes::QTY_TOO_MANY_DECIMALS) if s > QTY_SCALE

        q *= 10**(QTY_SCALE - s)
        raise B.invalid(nil, '数量が負です', error_code: ErrorCodes::NEGATIVE_VALUE) if q.negative?

        q
      end

      def amt(cell)
        a, s = Util.parse_dec(cell)
        raise B.invalid(nil, '金額は 0 以上の整数です', error_code: ErrorCodes::AMOUNT_NOT_NONNEG_INTEGER) if s != 0 || a.negative?

        a
      end

      # 表の行 → [[種類, 数量×1000, 金額]]。形の誤りは !INVALID
      def rows_of(rows, only_in)
        raise B.invalid(nil, '表が空です', error_code: ErrorCodes::TABLE_EMPTY) if rows.empty?

        out = []
        rows.each do |r|
          if r.length == 3 && r[0] == 'I'
            q = qty(r[1])
            a = amt(r[2])
            raise B.invalid(nil, '数量が 0 以下です', error_code: ErrorCodes::QTY_NOT_POSITIVE) if q <= 0

            out << ['I', q, a]
          elsif r.length == 2 && r[0] == 'O' && !only_in
            q = qty(r[1])
            raise B.invalid(nil, '数量が 0 以下です', error_code: ErrorCodes::QTY_NOT_POSITIVE) if q <= 0

            out << ['O', q, 0]
          else
            raise B.invalid(nil, '受払の行の形が不正です', error_code: ErrorCodes::BAD_LEDGER_ROW)
          end
        end
        out
      end

      def price_of(a, q, ps, mode)
        B.round_div(a * (10**(ps + QTY_SCALE)), q, mode) # q は rows_of が 0 より大きいと確かめた数量の合計
      end

      def pay_of(q_out, q_all, a_all, price, ps, mode)
        return a_all if q_out == q_all

        [a_all, B.round_div(q_out * price, 10**(ps + QTY_SCALE), mode)].min
      end

      # Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上
      def weighted(prices, quantities, scale, rounding)
        Util.check_enum(rounding, 4)
        pr = Util.parse_dec_list(prices, 12, 6)
        qs = Util.parse_dec_list(quantities, 12, 6)
        raise B.invalid(nil, '件数・桁数が不正です', error_code: ErrorCodes::WEIGHTED_ARGS_INVALID) if pr.empty? || pr.length != qs.length || scale.negative? || scale > 6
        raise B.invalid(nil, '負の単価・数量です', error_code: ErrorCodes::NEGATIVE_VALUE) if pr.any? { |p, _| p.negative? } || qs.any? { |q, _| q.negative? }

        sp = pr.map { |_, s| s }.max
        sq = qs.map { |_, s| s }.max
        ps = pr.map { |p, s| p * (10**(sp - s)) }
        qq = qs.map { |q, s| q * (10**(sq - s)) }
        raise B.invalid(nil, '数量の合計が 0 です', error_code: ErrorCodes::QTY_TOTAL_ZERO) if qq.sum.zero?

        num = ps.zip(qq).sum { |p, q| p * q }
        Util.fmt_dec_checked(B.round_div(num * (10**scale), qq.sum * (10**sp), rounding), scale)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AVERAGE_WEIGHTED, [prices, quantities, scale, rounding])
        raise
      end

      # 移動平均法の在庫の推移。結果の各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）
      def moving(rows, price_scale, rounding)
        Util.check_enum(rounding, 4)
        Util.need_items(rows)
        ps = price_scale
        raise B.invalid(nil, '平均単価の桁数が不正です', error_code: ErrorCodes::PRICE_SCALE_OUT_OF_RANGE) if ps.negative? || ps > 6

        rs = rows_of(rows, false)
        qq = 0
        aa = 0
        price = 0
        out = []
        rs.each do |kind, q, a|
          pay = 0
          if kind == 'I'
            qq += q
            aa += a
            price = price_of(aa, qq, ps, rounding)
          else
            raise B.invalid(nil, '在庫より多い払出です', error_code: ErrorCodes::ISSUE_MORE_THAN_STOCK) if q > qq

            pay = pay_of(q, qq, aa, price, ps, rounding)
            qq -= q
            aa -= pay
            price = 0 if qq.zero?
          end
          raise B.range_error('在庫が範囲の外です', error_code: ErrorCodes::STOCK_OUT_OF_RANGE) if qq >= AMOUNT_LIMIT || aa >= AMOUNT_LIMIT || price >= FIXED_LIMIT

          out << [B.format_decimal(qq, QTY_SCALE), aa.to_s, B.format_decimal(price, ps), pay.to_s]
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AVERAGE_MOVING, [rows, price_scale, rounding])
        raise
      end

      # 総平均法。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）
      def total(rows, issue_qty, price_scale, rounding)
        Util.check_enum(rounding, 4)
        Util.need_items(rows)
        iq, isc = Util.parse_dec(issue_qty)
        ps = price_scale
        raise B.invalid(nil, '平均単価の桁数が不正です', error_code: ErrorCodes::PRICE_SCALE_OUT_OF_RANGE) if ps.negative? || ps > 6

        rs = rows_of(rows, true)
        raise B.invalid(nil, '払出数量が不正です', error_code: ErrorCodes::ISSUE_QTY_INVALID) if isc > QTY_SCALE || iq.negative?

        iq *= 10**(QTY_SCALE - isc)
        qq = rs.sum { |_, q, _| q }
        aa = rs.sum { |_, _, a| a }
        raise B.invalid(nil, '払出数量が在庫より多いです', error_code: ErrorCodes::ISSUE_MORE_THAN_STOCK) if iq > qq
        raise B.range_error('在庫が範囲の外です', error_code: ErrorCodes::STOCK_OUT_OF_RANGE) if qq >= AMOUNT_LIMIT || aa >= AMOUNT_LIMIT

        price = price_of(aa, qq, ps, rounding)
        pay = iq.positive? ? pay_of(iq, qq, aa, price, ps, rounding) : 0
        [Util.fmt_dec_checked(price, ps), pay.to_s, B.format_decimal(qq - iq, QTY_SCALE), (aa - pay).to_s]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_AVERAGE_TOTAL, [rows, issue_qty, price_scale, rounding])
        raise
      end
    end
  end
end
