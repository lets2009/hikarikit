# frozen_string_literal: true

module HikariKit
  module Number
    # 番号の検査用数字（チェックデジット）。
    #
    # <tt>valid_*?</tt> は形式の検査だけを行う（実在する番号かどうかは分からない）。
    # 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
    # 必要なら先に {normalize} を通す。
    #
    # <tt>*_check_digit</tt> は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
    # 不正な入力は NumberError。
    module CheckDigits
      module_function

      # ---- 個人番号（マイナンバー） ------------------------------------------

      # 個人番号の検査用数字（番号法施行令 第 8 条）。body は先頭 11 桁。
      def my_number_check_digit(body)
        require_digits(body, 11, '個人番号の先頭 11 桁')
        sum = 0
        (1..11).each do |n|
          p = body[11 - n].ord - 48
          q = n <= 6 ? n + 1 : n - 5
          sum += p * q
        end
        r = sum % 11
        r <= 1 ? 0 : 11 - r
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, [body])
        raise
      end

      # 個人番号（12 桁）として正しいか。
      def valid_my_number?(s)
        digits?(s, 12) && my_number_check_digit(s[0, 11]) == s[11].ord - 48
      end

      # ---- 法人番号 -----------------------------------------------------------

      # 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
      # body は基礎番号 12 桁。
      def corporate_number_check_digit(body)
        require_digits(body, 12, '法人番号の基礎番号 12 桁')
        sum = 0
        (1..12).each do |n|
          p = body[12 - n].ord - 48
          sum += p * (n.odd? ? 1 : 2)
        end
        9 - sum % 9
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, [body])
        raise
      end

      # 法人番号（13 桁）として正しいか。
      def valid_corporate_number?(s)
        digits?(s, 13) && corporate_number_check_digit(s[1..]) == s[0].ord - 48
      end

      # 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ。
      def valid_invoice_number?(s)
        s.is_a?(String) && s.length == 14 && s[0] == 'T' && valid_corporate_number?(s[1..])
      end

      # ---- GTIN（JAN など） ----------------------------------------------------

      # GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
      # body は検査用数字を除いた 7・11・12・13 桁。
      def gtin_check_digit(body)
        require_digits(body, -1, 'GTIN')
        len = body.length
        unless [7, 11, 12, 13].include?(len)
          raise NumberError.new("GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）", error_code: ErrorCodes::BAD_GTIN_LENGTH)
        end

        sum = 0
        (1..len).each do |n|
          p = body[len - n].ord - 48
          sum += p * (n.odd? ? 3 : 1)
        end
        (10 - sum % 10) % 10
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, [body])
        raise
      end

      # GTIN（8・12・13・14 桁）として正しいか。
      def valid_gtin?(s)
        return false unless digits?(s, -1)

        len = s.length
        return false unless [8, 12, 13, 14].include?(len)

        gtin_check_digit(s[0, len - 1]) == s[len - 1].ord - 48
      end

      # ---- Luhn ---------------------------------------------------------------

      # Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上。
      def luhn_check_digit(body)
        require_digits(body, -1, 'Luhn')
        len = body.length
        sum = 0
        (1..len).each do |n|
          x = body[len - n].ord - 48
          if n.odd?
            x *= 2
            x -= 9 if x > 9
          end
          sum += x
        end
        (10 - sum % 10) % 10
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, [body])
        raise
      end

      # Luhn で正しいか（2 桁以上）。
      def valid_luhn?(s)
        return false if !digits?(s, -1) || s.length < 2

        luhn_check_digit(s[0, s.length - 1]) == s[s.length - 1].ord - 48
      end

      # ---- 正規化 ---------------------------------------------------------------

      # 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。nil は nil。
      def normalize(s)
        return nil if s.nil?

        out = []
        s.each_char do |c|
          next if " 　-‐−ー－―".include?(c)

          o = c.ord
          # ０-９ Ａ-Ｚ ａ-ｚ
          c = (o - 0xFEE0).chr if (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)
          out << c
        end
        out.join
      end

      # ---- 内部 -----------------------------------------------------------------

      # 半角数字だけで、len 桁（len<0 なら 1 桁以上）
      def digits?(s, len)
        return false if !s.is_a?(String) || s.empty? || (len >= 0 && s.length != len)

        s.match?(/\A[0-9]+\z/)
      end

      def require_digits(s, len, what)
        return if digits?(s, len)

        raise NumberError.new("#{what}は半角数字#{len >= 0 ? "#{len} 桁" : ''}で指定してください", error_code: ErrorCodes::BAD_DIGITS)
      end

      private_class_method :digits?, :require_digits
    end
  end
end
