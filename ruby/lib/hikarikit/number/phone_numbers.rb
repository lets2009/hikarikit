# frozen_string_literal: true

require_relative 'phone_area_table'

module HikariKit
  module Number
    # 電話番号・郵便番号の整形。
    #
    # 電話番号の固定電話の区切り（市外局番の長さ）は、総務省「電気通信番号指定状況」の
    # 固定電話（0AB～J 番号）のデータによる。元データで市外局番が決まらない番号
    # （まだ使われていない番号の範囲など）はエラーにする。
    module PhoneNumbers
      # 市外局番の先頭 → 市外局番の桁数（先頭の 0 を含む）
      RULES = PhoneAreaTable::RULES.split(';').each_with_object({}) do |r, h|
        eq = r.index('=')
        h[r[0, eq]] = r[(eq + 1)..].to_i
      end.freeze
      private_constant :RULES

      module_function

      # 電話番号をハイフン区切りにする。
      #
      # * 受け付ける形: 03-1234-5678 / 0312345678 / (03)1234-5678 / ０３－１２３４－５６７８ / +81-3-1234-5678 など
      #   （空白・ハイフン類・かっこ・ピリオドは無視、全角数字も可、+81 は 0 に直す）
      # * 固定電話（10 桁）: 市外局番-市内局番-加入者番号（03-1234-5678、0166-12-3456 など）
      # * 携帯・IP・M2M（060/070/080/090/050/020 の 11 桁）: 090-1234-5678
      # * 0120・0570・0990・0180（10 桁）: 0120-123-456。0800（11 桁）: 0800-123-4567
      #
      # 上のどれにも当たらないものは NumberError。
      def format_phone(s)
        d = phone_digits(s)
        raise invalid(s, error_code: ErrorCodes::CANNOT_FORMAT_PHONE) if d.nil? || !d.start_with?('0')

        n = d.length
        return "#{d[0, 4]}-#{d[4, 3]}-#{d[7..]}" if n == 11 && d.start_with?('0800')

        if n == 11
          p3 = d[0, 3]
          return "#{p3}-#{d[3, 4]}-#{d[7..]}" if %w[070 080 090 060 050 020].include?(p3)
        end
        if n == 10
          p4 = d[0, 4]
          return "#{p4}-#{d[4, 3]}-#{d[7..]}" if %w[0120 0570 0990 0180].include?(p4)

          if d[1] != '0'
            6.downto(2) do |k|
              len = RULES[d[0, k]]
              return "#{d[0, len]}-#{d[len, 6 - len]}-#{d[6..]}" if len
            end
          end
        end
        raise invalid(s, error_code: ErrorCodes::CANNOT_FORMAT_PHONE)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PHONE_NUMBERS_FORMAT_PHONE, [s])
        raise
      end

      # 電話番号として整形できれば true。
      def valid_phone?(s)
        format_phone(s)
        true
      rescue NumberError
        false
      end

      # 郵便番号を 123-4567 の形にする。先頭の 〒・空白・ハイフン類は無視し、全角数字も可。
      # 7 桁でなければ NumberError（実在するかは確かめない）。
      def format_postal_code(s)
        raise invalid(nil, error_code: ErrorCodes::CANNOT_FORMAT_POSTAL) unless s.is_a?(String)

        t = s.sub(/\A[ 　]+/, '').sub(/[ 　]+\z/, '')
        t = t[1..] if t.start_with?('〒')
        t = CheckDigits.normalize(t)
        raise invalid(s, error_code: ErrorCodes::CANNOT_FORMAT_POSTAL) if t.length != 7 || !t.match?(/\A[0-9]{7}\z/)

        "#{t[0, 3]}-#{t[3..]}"
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE, [s])
        raise
      end

      # 数字だけにする（+81 は 0 に）。使えない文字があれば nil。
      def phone_digits(s)
        return nil unless s.is_a?(String)

        sb = []
        s.each_char do |c|
          o = c.ord
          c = (o - 0xFEE0).chr if o >= 0xFF10 && o <= 0xFF19
          c = '+' if c == '＋'
          if (c >= '0' && c <= '9' && c.ord < 0x80) || c == '+'
            sb << c
          elsif !" 　-‐−ー－―()（）.".include?(c)
            return nil
          end
        end
        d = sb.join
        d = "0#{d[3..]}" if d.start_with?('+81')
        d.include?('+') ? nil : d
      end

      def invalid(s, error_code: nil)
        NumberError.new("整形できない番号です", error_code: error_code)
      end

      private_class_method :phone_digits, :invalid
    end
  end
end
