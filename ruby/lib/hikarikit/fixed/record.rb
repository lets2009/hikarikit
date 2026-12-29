# frozen_string_literal: true

module HikariKit
  module Fixed
    # 固定長のレコード。spec は 名前:位置:長さ:種類 を , でつなぐ
    module Record
      KINDS = %w[X M C 9 S].freeze
      CT = HikariKit::CharEncoding::Cp932Table

      module_function

      def al?(c)
        (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z')
      end

      def digit?(c)
        c >= '0' && c <= '9'
      end

      def isname?(n)
        !n.empty? && (al?(n[0]) || n[0] == '_') && n.each_char.all? { |c| al?(c) || digit?(c) || c == '_' }
      end

      # → [[名前, 位置(1 始まり), 長さ, 種類]]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE
      def parse_spec(spec)
        raise B.invalid('1', error_code: ErrorCodes::SPEC_EMPTY) if spec.empty?

        items = spec.split(',', -1)
        raise B.range_error('項目が多すぎます', error_code: ErrorCodes::TOO_MANY_FIELDS) if items.length > MAX_FIELDS

        out = []
        names = {}
        items.each_with_index do |it, idx|
          n = idx + 1
          p = B.split_all(it, ':')
          raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if p.length != 4 || !isname?(p[0]) || !KINDS.include?(p[3])

          [p[1], p[2]].each do |x|
            raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if !B.ascii_digits?(x) || x.length > 9
          end
          pos = p[1].to_i
          ln = p[2].to_i
          raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if pos < 1 || ln < 1
          raise B.range_error('レコードが長すぎます', error_code: ErrorCodes::RECORD_TOO_LONG) if pos + ln - 1 > MAX_WIDTH
          raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if p[3] == 'M' && ln.odd?

          if p[0][0] != '_'
            raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if names.key?(p[0])

            names[p[0]] = true
          end
          out << [p[0], pos, ln, p[3]]
        end
        spans = out.each_with_index.map { |(_, pos, ln, _), i| [pos, pos + ln - 1, i + 1] }.sort
        spans.each_cons(2) do |a, b|
          raise B.invalid([a[2], b[2]].max.to_s, error_code: ErrorCodes::BAD_FIELD_DEFINITION) if b[0] <= a[1]
        end
        out
      end

      def reclen(fields)
        fields.map { |_, pos, ln, _| pos + ln - 1 }.max
      end

      # バイトの配列 → 値。形が合わなければ !PARSE
      def decode_field(raw, kind)
        chars = []
        i = 0
        while i < raw.length
          c, n = CT.decode_at(raw, i)
          raise B.parse_error('CP932 として読めません', error_code: ErrorCodes::BAD_CP932_BYTES) if c.nil?

          chars << [c, n]
          i += n
        end
        case kind
        when 'X'
          raise B.parse_error('半角の項目に全角があります', error_code: ErrorCodes::FIELD_KIND_MISMATCH) if chars.any? { |_, n| n != 1 }

          return chars.map { |c, _| c }.pack('U*').sub(/ +\z/, '')
        when 'M'
          raise B.parse_error('全角の項目に半角があります', error_code: ErrorCodes::FIELD_KIND_MISMATCH) if chars.any? { |_, n| n != 2 }

          return chars.map { |c, _| c }.pack('U*').sub(/　+\z/, '')
        when 'C'
          return chars.map { |c, _| c }.pack('U*').sub(/ +\z/, '')
        end
        raise B.parse_error('数字の項目に半角英数以外があります', error_code: ErrorCodes::NOT_A_NUMBER) unless raw.all? { |b| b < 0x80 }

        t = raw.pack('C*')
        return '' if t.match?(/\A *\z/)

        neg = false
        if kind == 'S' && (t[0] == '-' || t[0] == '+')
          neg = t[0] == '-'
          t = t[1..]
        end
        raise B.parse_error('数字の項目が数字ではありません', error_code: ErrorCodes::NOT_A_NUMBER) if t.empty? || !t.match?(/\A[0-9]+\z/)

        t = t.sub(/\A0+/, '')
        t = '0' if t.empty?
        neg && t != '0' ? "-#{t}" : t
      end

      def split_bytes(data, fields)
        raise B.parse_error('レコードの長さが定義と違います', error_code: ErrorCodes::RECORD_LENGTH_MISMATCH) if data.length != reclen(fields)

        out = []
        fields.each do |name, pos, ln, kind|
          next if name[0] == '_'

          out << [name, decode_field(data[pos - 1, ln], kind)]
        end
        out
      end

      def line_bytes(line)
        out = []
        line.each_char.with_index do |c, i|
          b = CT.encode_cp(c.ord)
          raise B.invalid(i.to_s, error_code: ErrorCodes::CHAR_NOT_IN_CP932) if b.nil?

          out.concat(b)
        end
        out
      end

      # 値 → ちょうど ln バイト（バイトの配列）
      def encode_field(name, value, ln, kind)
        begin
          b = line_bytes(value)
        rescue B::Error => e
          raise B.invalid(name, error_code: e.error_code)
        end
        case kind
        when 'X'
          raise B.invalid(name, error_code: ErrorCodes::VALUE_KIND_MISMATCH) if b.any? { |x| x >= 0x80 && !(x >= 0xA1 && x <= 0xDF) } || b.length != value.length

          pad = [0x20]
        when 'M'
          raise B.invalid(name, error_code: ErrorCodes::VALUE_KIND_MISMATCH) if b.length != 2 * value.length

          pad = CT.encode_cp(0x3000)
        when 'C'
          pad = [0x20]
        else
          if value.empty?
            return [0x20] * ln
          end

          t = value
          neg = false
          if kind == 'S' && t[0] == '-'
            neg = true
            t = t[1..]
          end
          raise B.invalid(name, error_code: ErrorCodes::VALUE_NOT_A_NUMBER) if t.empty? || !t.match?(/\A[0-9]+\z/)

          t = t.sub(/\A0+/, '')
          t = '0' if t.empty?
          neg = false if t == '0'
          digits = (neg ? '-' : '') + t
          raise B.range_error('桁があふれます', error_code: ErrorCodes::DIGITS_OVERFLOW) if digits.length > ln

          s = neg ? "-#{'0' * (ln - digits.length)}#{t}" : "#{'0' * (ln - digits.length)}#{t}"
          return s.bytes
        end
        raise B.range_error('項目の長さを超えています', error_code: ErrorCodes::VALUE_TOO_LONG) if b.length > ln

        b + (pad * ((ln - b.length) / pad.length))
      end

      def join_bytes(spec, table)
        B.need_columns(table, 2)
        fields = parse_spec(spec)
        vals = {}
        table.each do |row|
          raise B.invalid(row[0], error_code: ErrorCodes::FIELD_NAME_MISMATCH) if vals.key?(row[0])

          vals[row[0]] = row[1]
        end
        names = fields.reject { |f| f[0][0] == '_' }.to_h { |f| [f[0], true] }
        vals.each_key { |k| raise B.invalid(k, error_code: ErrorCodes::FIELD_NAME_MISMATCH) unless names.key?(k) }
        buf = [0x20] * reclen(fields)
        fields.each do |name, pos, ln, kind|
          next if name[0] == '_'
          raise B.invalid(name, error_code: ErrorCodes::FIELD_NAME_MISMATCH) unless vals.key?(name)

          buf[pos - 1, ln] = encode_field(name, vals[name], ln, kind)
        end
        buf
      end

      # レコードの長さ（バイト）
      def record_length(spec)
        reclen(parse_spec(spec))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RECORD_RECORD_LENGTH, [spec])
        raise
      end

      # 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が _ で始まる項目は含めない）
      def split(line, spec)
        fields = parse_spec(spec)
        split_bytes(line_bytes(line), fields)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RECORD_SPLIT, [line, spec])
        raise
      end

      # 1 レコード（CP932 のバイト列）を項目に切る
      def split_hex(data, spec)
        split_bytes(data.bytes, parse_spec(spec))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RECORD_SPLIT_HEX, [data, spec])
        raise
      end

      # 項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前
      def join_hex(spec, table)
        join_bytes(spec, table).pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RECORD_JOIN_HEX, [spec, table])
        raise
      end

      # 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）
      def join(spec, table)
        b = join_bytes(spec, table)
        out = []
        i = 0
        while i < b.length
          c, n = CT.decode_at(b, i)
          out << c
          i += n
        end
        out.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_RECORD_JOIN, [spec, table])
        raise
      end
    end
  end
end
