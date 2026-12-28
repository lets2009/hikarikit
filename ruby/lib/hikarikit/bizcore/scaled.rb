# frozen_string_literal: true

module HikariKit
  module Bizcore
    # 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュールが使う）。
    #
    # 小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
    # 途中の計算は 64 ビットを超えてよい。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
    module Scaled
      I64 = (1 << 63) - 1
      N_MAX = 100_000
      DIG_TOTAL = 15
      DIG_FRAC = 9
      SCALED_MAX = 10**15

      module_function

      # 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE
      def ck(x)
        Bizcore.check_i64(x)
      end

      # 小数の文字列 → [整数, 小数点以下の桁数]。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE
      def parse_dec(s)
        m = s.is_a?(String) ? Bizcore::DEC_RE.match(s) : nil
        raise Bizcore.invalid(nil, '小数ではありません', error_code: ErrorCodes::NOT_DECIMAL) unless m

        ip = m[2]
        fp = m[3] || ''
        raise Bizcore.range_error('小数の桁が多すぎます', error_code: ErrorCodes::DECIMAL_TOO_LONG) if ip.length + fp.length > DIG_TOTAL || fp.length > DIG_FRAC

        v = (ip + fp).to_i
        [m[1].empty? ? v : -v, fp.length]
      end

      # spec の小数 → [整数, 桁数]。形・桁数の誤りは !INVALID@名前
      def s_dec(spec, name)
        parse_dec(spec[name])
      rescue Bizcore::Error
        raise Bizcore.invalid(name, '小数の指定が不正です', error_code: ErrorCodes::BAD_DECIMAL_SPEC)
      end

      # 桁数 sc の整数 m を桁数 s（s >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE
      def rescale(m, sc, s)
        x = m * (10**(s - sc))
        raise Bizcore.range_error('値が大きすぎます', error_code: ErrorCodes::VALUE_TOO_LARGE) if x.abs >= SCALED_MAX

        x
      end

      # 小数の文字列の一覧 → [共通の桁数にそろえた整数の配列, S]。空の一覧は [[], 0]。件数が nmax を超えれば !RANGE
      def parse_dlist(items, nmax = N_MAX)
        return [[], 0] if items.empty?

        ps = items.map { |p| parse_dec(p) }
        raise Bizcore.range_error('件数が多すぎます', error_code: ErrorCodes::TOO_MANY_ITEMS) if ps.length > nmax

        s = ps.map { |_, sc| sc }.max
        [ps.map { |m, sc| rescale(m, sc, s) }, s]
      end

      # 桁数 s の整数の配列を桁数 s2（>= s）にそろえる
      def realign(xs, s, s2)
        xs.map { |x| rescale(x, s, s2) }
      end

      def need_list(items, nmax = N_MAX)
        raise Bizcore.range_error('件数が多すぎます', error_code: ErrorCodes::TOO_MANY_ITEMS) if items.length > nmax

        items
      end

      def need_rows(rows, nmax = N_MAX)
        raise Bizcore.range_error('行が多すぎます', error_code: ErrorCodes::TOO_MANY_ROWS) if rows.length > nmax

        rows
      end

      # [整数, 桁数] → 小数の文字列（桁数どおり。-0 は 0）
      def fmt_dec(m, sc)
        neg = m.negative?
        a = neg ? -m : m
        body = a.to_s
        if sc.positive?
          body = body.rjust(sc + 1, '0')
          body = "#{body[0...-sc]}.#{body[-sc..]}"
        end
        neg && a != 0 ? "-#{body}" : body
      end

      # 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE
      def fmt_ans(m, sc)
        fmt_dec(ck(m), sc)
      end

      # 端数処理の番号 0〜3（外は !INVALID）
      def p_mode(mode)
        Bizcore.check_round_mode(mode)
      end

      # 小数点以下の桁数 0〜9（外は !INVALID）
      def p_digits(d)
        raise Bizcore.invalid(nil, '桁数が 0〜9 ではありません', error_code: ErrorCodes::BAD_DIGITS) if !d.is_a?(Integer) || d.negative? || d > DIG_FRAC

        d
      end

      # num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）
      def div_round_nock(num, den, e, mode)
        return Bizcore.round_div(num * (10**e), den, mode) if e >= 0

        Bizcore.round_div(num, den * (10**-e), mode)
      end

      # num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE
      def div_round(num, den, e, mode)
        ck(div_round_nock(num, den, e, mode))
      end

      # 値 num ÷ (den × 10^s_from)（den > 0）を、小数点以下 d 桁の整数に端数処理する
      def scaled_div(num, den, s_from, d, mode)
        div_round(num, den, d - s_from, mode)
      end

      # sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。整数の平方根で正確に
      def sqrt_ratio_round(w, d, e, mode)
        x = w * (10**(2 * e))
        r = Bizcore.isqrt(x / d)
        return ck(r) if mode.zero?

        exact = (r * r * d == x)
        return ck(r + (exact ? 0 : 1)) if mode == 2

        lhs = 4 * x
        rhs = d * ((2 * r + 1)**2)
        up = mode == 1 ? lhs >= rhs : (lhs > rhs || (lhs == rhs && r.odd?))
        ck(r + (up ? 1 : 0))
      end

      # 10^k（k は 0〜18。外は !RANGE）
      def pow10(k)
        raise Bizcore.range_error('桁が大きすぎます', error_code: ErrorCodes::VALUE_TOO_LARGE) if k.negative? || k > 18

        10**k
      end
    end
  end
end
