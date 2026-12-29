# frozen_string_literal: true

module HikariKit
  module Validate
    B = HikariKit::Bizcore
    K = HikariKit::Migrate::Core
    C = HikariKit::DatesCalc::Core
    CATCH = K::CATCH

    # 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（関数 id validate.value.*）
    module ValueCheck
      ATEXT = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!\#$%&'*+/=?^_`{|}~.-"
      ALNUM = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'
      CLASSES = [
        [1, ->(o) { o >= 0x30 && o <= 0x39 }],
        [2, ->(o) { o >= 0x41 && o <= 0x5A }],
        [4, ->(o) { o >= 0x61 && o <= 0x7A }],
        [8, ->(o) { o >= 0x21 && o <= 0x7E && !((o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)) }],
        [16, ->(o) { o == 0x20 }],
        [32, ->(o) { (o >= 0x30A1 && o <= 0x30F6) || [0x30FB, 0x30FC].include?(o) }],
        [64, ->(o) { (o >= 0x3041 && o <= 0x3096) || o == 0x30FC }],
        [128, ->(o) { o >= 0xFF61 && o <= 0xFF9F }],
        [256, ->(o) { o == 0x3000 }],
        [512, ->(o) { (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A) }],
        [1024, ->(o) { (o >= 0x4E00 && o <= 0x9FFF) || (o >= 0x3400 && o <= 0x4DBF) || [0x3005, 0x3006].include?(o) }]
      ].freeze

      module_function

      def date_parts(t, sep)
        if sep.empty?
          return nil if t.length != 8

          y = t[0, 4]
          m = t[4, 2]
          d = t[6..]
        else
          return nil if t.length != 10 || t[4] != sep || t[7] != sep

          y = t[0, 4]
          m = t[5, 2]
          d = t[8..]
        end
        return nil unless K.isdig(y) && K.isdig(m) && K.isdig(d)

        y = y.to_i
        m = m.to_i
        d = d.to_i
        return nil if y < 1 || m < 1 || m > 12 || d < 1 || d > C.dim(y, m)

        [y, m, d]
      end

      def mask_parse(mask)
        out = []
        i = 0
        while i < mask.length
          c = mask[i]
          if c == '\\'
            raise B.invalid(error_code: ErrorCodes::BAD_MASK) if i + 1 >= mask.length

            out << [:lit, mask[i + 1]]
            i += 2
          else
            out << ("9AaZN*K".include?(c) ? [:cls, c] : [:lit, c])
            i += 1
          end
        end
        out
      end

      def mask_ok?(kind, ch, c)
        o = c.ord
        return c == ch if kind == :lit

        case ch
        when '9' then o >= 0x30 && o <= 0x39
        when 'A' then o >= 0x41 && o <= 0x5A
        when 'a' then o >= 0x61 && o <= 0x7A
        when 'Z' then (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)
        when 'N' then (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)
        when '*' then true
        else (o >= 0x30A1 && o <= 0x30F6) || [0x30FB, 0x30FC].include?(o)
        end
      end

      # 日付の読み取り（和暦・漢数字なども）で読めるか
      def date_ok?(t)
        HikariKit::DatesText::DateText.parse_date(t)
        true
      rescue *CATCH
        false
      end

      def sign_body(t)
        ['+', '-'].include?(t[0, 1]) ? t[1..] : t
      end

      def is_integer(t)
        body = sign_body(t)
        K.isdig(body) && body.length <= 38
      end

      def is_decimal(t, prec, scale)
        raise B.invalid(error_code: ErrorCodes::BAD_DECIMAL_SPEC) if prec < 1 || prec > 38 || scale.negative? || scale > prec

        body = sign_body(t)
        ip, dot, fp = body.partition('.')
        return false if !K.isdig(ip) || (!dot.empty? && !K.isdig(fp))

        ip = ip.sub(/\A0+/, '')
        fp.length <= scale && ip.length <= prec - scale
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_DECIMAL, [t, prec, scale])
        raise
      end

      def is_date(t, mode)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)
        return date_ok?(t) if mode == 2
        return true if date_parts(t, '-')

        mode == 1 && !(date_parts(t, '/') || date_parts(t, '')).nil?
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_DATE, [t, mode])
        raise
      end

      def is_time(t, mode)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)

        n = mode == 2 ? 8 : 5
        return false if t.length != n || t[2] != ':' || (mode == 2 && t[5] != ':')

        hh = t[0, 2]
        mm = t[3, 2]
        ss = mode == 2 ? t[6..] : '00'
        return false unless K.isdig(hh) && K.isdig(mm) && K.isdig(ss)

        h = hh.to_i
        m = mm.to_i
        s = ss.to_i
        return m.zero? if mode == 1 && h == 24

        h <= 23 && m <= 59 && s <= 59
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_TIME, [t, mode])
        raise
      end

      def is_year_month(t)
        return false if t.length != 7 || t[4] != '-' || !K.isdig(t[0, 4]) || !K.isdig(t[5..])

        t[0, 4].to_i >= 1 && t[5..].to_i >= 1 && t[5..].to_i <= 12
      end

      def is_postal(t, mode)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(mode)
        return K.isdig(t[0, 3]) && K.isdig(t[4..]) if t.length == 8 && t[3] == '-'

        mode == 1 && t.length == 7 && K.isdig(t)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_POSTAL, [t, mode])
        raise
      end

      def is_email(t, mode)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(mode)
        return false if t.length > 254 || t.count('@') != 1

        local, _, domain = t.partition('@')
        return false if !local.length.between?(1, 64) || local.each_char.any? { |c| !ATEXT.include?(c) }
        return false if mode.zero? && (local[0] == '.' || local[-1] == '.' || local.include?('..'))

        labels = domain.split('.', -1)
        return false if labels.length < 2

        labels.each do |lb|
          return false if !lb.length.between?(1, 63) || lb[0] == '-' || lb[-1] == '-' || lb.each_char.any? { |c| !ALNUM.include?(c) && c != '-' }
        end
        !K.isdig(labels[-1])
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_EMAIL, [t, mode])
        raise
      end

      def is_charset(t, classes)
        raise B.invalid(error_code: ErrorCodes::BAD_CHARSET_CLASSES) if classes < 1 || classes > 2047

        fs = CLASSES.select { |bit, _| (classes & bit) != 0 }.map { |_, f| f }
        t.each_codepoint.all? { |o| fs.any? { |f| f.call(o) } }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_IS_CHARSET, [t, classes])
        raise
      end

      def matches_mask(t, mask)
        m = mask_parse(mask)
        raise B.invalid(error_code: ErrorCodes::BAD_MASK) if m.empty?
        return false if t.length != m.length

        m.each_with_index.all? { |(k, ch), i| mask_ok?(k, ch, t[i]) }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_MATCHES_MASK, [t, mask])
        raise
      end

      def compare_decimal(a, b)
        K.dec_cmp(K.read_number(a, 0), K.read_number(b, 0))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_VALUE_COMPARE_DECIMAL, [a, b])
        raise
      end
    end
  end
end
