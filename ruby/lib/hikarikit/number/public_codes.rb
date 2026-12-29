# frozen_string_literal: true

module HikariKit
  module Number
    # 公的なコードの検査数字（全国地方公共団体コード・学校コード・保険者番号）と都道府県コード。
    #
    # <tt>valid_*?</tt> は形式の検査だけ（実在するかは分からない）。不正な入力は false。
    # <tt>*_check_digit</tt> は不正な入力に NumberError。
    module PublicCodes
      PREFECTURES = %w[
        北海道 青森県 岩手県 宮城県 秋田県 山形県 福島県 茨城県 栃木県 群馬県
        埼玉県 千葉県 東京都 神奈川県 新潟県 富山県 石川県 福井県 山梨県 長野県
        岐阜県 静岡県 愛知県 三重県 滋賀県 京都府 大阪府 兵庫県 奈良県 和歌山県
        鳥取県 島根県 岡山県 広島県 山口県 徳島県 香川県 愛媛県 高知県 福岡県
        佐賀県 長崎県 熊本県 大分県 宮崎県 鹿児島県 沖縄県
      ].freeze
      SCHOOL_KINDS = 'A1A2B1C1C2D1D2E1F1F2G1H1H2'
      private_constant :SCHOOL_KINDS

      module_function

      # ---- 都道府県コード ---------------------------------------------------

      # 都道府県コード（JIS X 0401。"01"〜"47"）から都道府県名。不正なら nil。
      def prefecture_name(code)
        return nil unless digits?(code, 2)

        n = code.to_i
        n >= 1 && n <= 47 ? PREFECTURES[n - 1] : nil
      end

      # ---- 全国地方公共団体コード -------------------------------------------

      # 全国地方公共団体コードの検査数字（総務省「全国地方公共団体コード仕様」第 11 項）。body は第 1〜5 桁。
      def local_government_code_check_digit(body)
        raise NumberError.new("地方公共団体コードの第 1〜5 桁は半角数字 5 桁で指定してください", error_code: ErrorCodes::BAD_PUBLIC_CODE_BODY) unless digits?(body, 5)

        w = [6, 5, 4, 3, 2]
        sum = 0
        5.times { |i| sum += (body[i].ord - 48) * w[i] }
        (11 - sum % 11) % 10
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT, [body])
        raise
      end

      # 全国地方公共団体コード（6 桁。都道府県番号 01〜47）として正しいか。
      def valid_local_government_code?(code)
        return false if !digits?(code, 6) || prefecture_name(code[0, 2]).nil?

        local_government_code_check_digit(code[0, 5]) == code[5].ord - 48
      end

      # ---- 学校コード -------------------------------------------------------

      # 学校コードの検査数字（文部科学省「学校コードについて」別添 1 別紙の計算）。
      # 計算に使うのは形（先頭が A〜H の英大文字、残り 11 桁が数字）だけで、学校種や都道府県番号の範囲は見ない。
      # body は先頭 12 桁（例 "B14821234567"）。
      def school_code_check_digit(body)
        if !body.is_a?(String) || body.length != 12 || body[0] < 'A' || body[0] > 'H' || !digits?(body[1..], 11)
          raise NumberError.new("学校コードの先頭 12 桁が不正です", error_code: ErrorCodes::BAD_PUBLIC_CODE_BODY)
        end

        school_cd(body, true)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT, [body])
        raise
      end

      # 学校コード（13 桁）として正しいか。lenient が true なら「積の桁を足さない計算」の検査数字も正しいとする。
      # 文部科学省の学校コード一覧には、この計算で付けられたとみられる番号が約 200 件ある（2023〜2026 年設定）。
      # false（既定）なら文部科学省の資料どおりの計算だけを正しいとする。
      def valid_school_code?(code, lenient = false)
        return false if !code.is_a?(String) || code.length != 13 || !school_body_ok?(code[0, 12])

        c = code[12]
        return false if c < '0' || c > '9'

        cd = c.ord - 48
        cd == school_cd(code, true) || (lenient && cd == school_cd(code, false))
      end

      # 学校種（A1〜H2）・都道府県番号 01〜47・設置区分 1〜3・学校番号（先頭が 0 でない 7 桁）
      def school_body_ok?(b)
        return false if b.nil? || b.length != 12

        k = SCHOOL_KINDS.index(b[0, 2])
        return false if k.nil? || k.odd?
        return false if prefecture_name(b[2, 2]).nil?

        div = b[4]
        return false if div < '1' || div > '3'

        digits?(b[5, 7], 7) && b[5] != '0'
      end

      def school_cd(code, split)
        digits = Kernel.format('%02d', code[0].ord - 'A'.ord + 1) + code[1, 11]
        sum = 0
        digits.each_char.with_index do |ch, i|
          p = (ch.ord - 48) * (i.even? ? 1 : 2)
          sum += split ? p / 10 + p % 10 : p
        end
        (10 - sum % 10) % 10
      end

      # ---- 保険者番号 -------------------------------------------------------

      # 保険者番号の検証番号（法別番号・都道府県番号・保険者別番号の末尾から 2・1 を交互に掛け、積の桁を足す）。
      # body は検証番号を除いた 7 桁（国民健康保険は 5 桁）。
      def insurer_number_check_digit(body)
        unless digits?(body, 7) || digits?(body, 5)
          raise NumberError.new("保険者番号は検証番号を除いて 7 桁（国民健康保険は 5 桁）で指定してください", error_code: ErrorCodes::BAD_PUBLIC_CODE_BODY)
        end

        sum = 0
        (1..body.length).each do |n|
          p = (body[body.length - n].ord - 48) * (n.odd? ? 2 : 1)
          sum += p / 10 + p % 10
        end
        (10 - sum % 10) % 10
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT, [body])
        raise
      end

      # 保険者番号（8 桁。国民健康保険は 6 桁）として正しいか。
      def valid_insurer_number?(code)
        return false if !digits?(code, 8) && !digits?(code, 6)

        insurer_number_check_digit(code[0, code.length - 1]) == code[code.length - 1].ord - 48
      end

      def digits?(s, len)
        s.is_a?(String) && s.length == len && s.match?(/\A[0-9]*\z/)
      end

      private_class_method :digits?, :school_body_ok?, :school_cd
    end
  end
end
