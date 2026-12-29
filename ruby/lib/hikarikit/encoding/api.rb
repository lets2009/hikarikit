# frozen_string_literal: true

module HikariKit
  module CharEncoding
    B = HikariKit::Bizcore
    MAX_MAP = 10_000
    T = Cp932Table
    CT = CodecTables

    # 文字列の位置は「文字（コードポイント）の 0 始まり」、バイト列の位置は「バイトの 0 始まり」。
    # 変換できない所の位置は where（!INVALID@位置）。バイト列は ASCII-8BIT の String。
    module Util
      HEX = /\A[0-9a-fA-F]+\z/.freeze

      module_function

      def parse_u(tok)
        return nil unless tok.start_with?('U+')

        h = tok[2..]
        return nil if h.length < 4 || h.length > 6 || !HEX.match?(h)

        v = h.to_i(16)
        return nil if v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)

        v
      end

      # 置き換え表 → { 元の 1 文字のコードポイント => 置き換えのコードポイントの配列 }。誤りは !INVALID@map:何番目（1 始まり）
      def parse_map(m)
        out = {}
        return out if m.empty?

        items = m.split(';', -1)
        raise B.range_error('置き換え表の項目が多すぎます', error_code: ErrorCodes::TABLE_TOO_LARGE) if items.length > MAX_MAP

        items.each_with_index do |item, idx|
          where = "map:#{idx + 1}"
          raise B.invalid(where, error_code: ErrorCodes::BAD_REPLACE_TABLE) unless item.include?('=')

          left, right = item.split('=', 2)
          right ||= ''
          src = parse_u(left.to_s)
          raise B.invalid(where, error_code: ErrorCodes::BAD_REPLACE_TABLE) if src.nil?

          dst = []
          unless right.empty?
            right.split(',', -1).each do |tok|
              v = parse_u(tok)
              raise B.invalid(where, error_code: ErrorCodes::BAD_REPLACE_TABLE) if v.nil?

              dst << v
            end
          end
          raise B.invalid(where, error_code: ErrorCodes::BAD_REPLACE_TABLE) if dst.length > 8 || out.key?(src)

          out[src] = dst
        end
        out
      end
    end

    # 外字の置き換え表の適用
    module Convert
      module_function

      # 置き換え表（U+301C=U+FF5E を ; でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目
      def apply_replace_table(s, replace_map)
        mp = Util.parse_map(replace_map)
        out = []
        s.each_codepoint do |c|
          r = mp[c]
          if r.nil?
            out << c
          else
            out.concat(r)
          end
        end
        out.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CONVERT_APPLY_REPLACE_TABLE, [s, replace_map])
        raise
      end
    end

    # 厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置
    def self.utf8_decode(d)
      out = []
      i = 0
      n = d.length
      while i < n
        b = d[i]
        if b < 0x80
          out << b
          i += 1
          next
        end
        if b >= 0xC2 && b <= 0xDF
          need = 1
          lo = 0x80
          hi = 0xBF
        elsif b == 0xE0
          need = 2
          lo = 0xA0
          hi = 0xBF
        elsif (b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF
          need = 2
          lo = 0x80
          hi = 0xBF
        elsif b == 0xED
          need = 2
          lo = 0x80
          hi = 0x9F
        elsif b == 0xF0
          need = 3
          lo = 0x90
          hi = 0xBF
        elsif b >= 0xF1 && b <= 0xF3
          need = 3
          lo = 0x80
          hi = 0xBF
        elsif b == 0xF4
          need = 3
          lo = 0x80
          hi = 0x8F
        else
          raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF8)
        end
        raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF8) if i + need >= n
        raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF8) unless d[i + 1] >= lo && d[i + 1] <= hi

        (2..need).each do |k|
          raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF8) unless d[i + k] >= 0x80 && d[i + k] <= 0xBF
        end
        o = case need
            when 1 then ((b & 0x1F) << 6) | (d[i + 1] & 0x3F)
            when 2 then ((b & 0x0F) << 12) | ((d[i + 1] & 0x3F) << 6) | (d[i + 2] & 0x3F)
            else ((b & 0x07) << 18) | ((d[i + 1] & 0x3F) << 12) | ((d[i + 2] & 0x3F) << 6) | (d[i + 3] & 0x3F)
            end
        out << o
        i += need + 1
      end
      out.pack('U*')
    end

    # UTF-8
    module Utf8
      module_function

      # 文字列 → UTF-8 のバイト列（BOM は付けない）
      def encode(s)
        s.b
      end

      # UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す
      def decode(data)
        CharEncoding.utf8_decode(data.bytes)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_UTF8_DECODE, [data])
        raise
      end

      def is_valid(data)
        CharEncoding.utf8_decode(data.bytes)
        true
      rescue B::Error
        false
      end
    end

    # UTF-16。endian 0 ビッグ・1 リトル（decode だけ 2 は先頭の BOM で判定）
    module Utf16
      module_function

      def encode(s, endian, bom)
        raise B.invalid(nil, 'バイト順が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(endian)

        units = bom ? [0xFEFF] : []
        s.each_codepoint do |o|
          if o >= 0x10000
            o -= 0x10000
            units << (0xD800 | (o >> 10)) << (0xDC00 | (o & 0x3FF))
          else
            units << o
          end
        end
        out = []
        units.each do |u|
          if endian.zero?
            out << (u >> 8) << (u & 0xFF)
          else
            out << (u & 0xFF) << (u >> 8)
          end
        end
        out.pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_UTF16_ENCODE, [s, endian, bom])
        raise
      end

      # 対のないサロゲート・奇数の長さは !INVALID@バイト位置。endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）
      def decode(data, endian)
        look_endian = endian
        raise B.invalid(nil, 'バイト順が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(endian)

        d = data.bytes
        start = 0
        if endian == 2
          if d[0, 2] == [0xFE, 0xFF]
            endian = 0
          elsif d[0, 2] == [0xFF, 0xFE]
            endian = 1
          else
            raise B.invalid('0', error_code: ErrorCodes::NO_BOM)
          end
          start = 2
        end
        out = []
        i = start
        n = d.length
        while i < n
          raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF16) if i + 1 >= n

          u = endian.zero? ? ((d[i] << 8) | d[i + 1]) : ((d[i + 1] << 8) | d[i])
          if u >= 0xD800 && u <= 0xDBFF
            raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF16) if i + 3 >= n

            v = endian.zero? ? ((d[i + 2] << 8) | d[i + 3]) : ((d[i + 3] << 8) | d[i + 2])
            raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF16) unless v >= 0xDC00 && v <= 0xDFFF

            out << (0x10000 + ((u - 0xD800) << 10) + (v - 0xDC00))
            i += 4
          elsif u >= 0xDC00 && u <= 0xDFFF
            raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_UTF16)
          else
            out << u
            i += 2
          end
        end
        out.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_UTF16_DECODE, [data, look_endian])
        raise
      end
    end

    # バイト列の先頭の BOM
    module Bom
      module_function

      def kind(d)
        return ['utf8', 3] if d[0, 3] == [0xEF, 0xBB, 0xBF]
        return ['utf32le', 4] if d[0, 4] == [0xFF, 0xFE, 0x00, 0x00]
        return ['utf32be', 4] if d[0, 4] == [0x00, 0x00, 0xFE, 0xFF]
        return ['utf16le', 2] if d[0, 2] == [0xFF, 0xFE]
        return ['utf16be', 2] if d[0, 2] == [0xFE, 0xFF]

        ['none', 0]
      end

      # BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none
      def detect(data)
        kind(data.bytes)[0]
      end

      # 先頭の BOM を取り除く（無ければそのまま）
      def strip(data)
        d = data.bytes
        d[kind(d)[1]..].pack('C*')
      end
    end

    # CP932（Windows の Shift_JIS）。同じ字が複数のコードに当たるときは Windows と同じ（髙=FBFC・①=8740）
    module Cp932
      module_function

      # (元の位置, 置き換えたあとの文字のコードポイント) の並びを yield する
      def each_piece(s, mp)
        i = 0
        s.each_codepoint do |c|
          r = mp[c]
          if r.nil?
            yield i, c
          else
            r.each { |rc| yield i, rc }
          end
          i += 1
        end
      end

      # 文字列 → CP932 のバイト列。置き換え表を先に適用する。on_error 0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす
      def encode(s, on_error, replace_map = '')
        raise B.invalid(nil, '変換できない文字の扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2, 3].include?(on_error)

        mp = Util.parse_map(replace_map)
        out = []
        each_piece(s, mp) do |i, c|
          b = T.encode_cp(c)
          if b.nil?
            raise B.invalid(i.to_s, error_code: ErrorCodes::CHAR_NOT_CONVERTIBLE) if on_error.zero?

            if on_error == 1
              b = [0x3F]
            elsif on_error == 2
              b = T.encode_cp(0x3013)
            else
              next
            end
          end
          out.concat(b)
        end
        out.pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CP932_ENCODE, [s, on_error, replace_map])
        raise
      end

      # CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1
      def find_unconvertible(s, replace_map = '')
        mp = Util.parse_map(replace_map)
        each_piece(s, mp) do |i, c|
          return i if T.encode_cp(c).nil?
        end
        -1
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CP932_FIND_UNCONVERTIBLE, [s, replace_map])
        raise
      end

      # CP932 のバイト列 → 文字列。on_error 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
      def decode(data, on_error)
        raise B.invalid(nil, '読めないバイトの扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(on_error)

        d = data.bytes
        out = []
        i = 0
        while i < d.length
          c, n = T.decode_at(d, i)
          if c.nil?
            raise B.invalid(i.to_s, error_code: ErrorCodes::BAD_BYTES) if on_error.zero?

            out << 0xFFFD if on_error == 1
          else
            out << c
          end
          i += n
        end
        out.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CP932_DECODE, [data, on_error])
        raise
      end

      # ---- 固定長・文字の検査が使う 1 文字の部品

      # 1 文字 → CP932 のバイト列（バイナリの String。表せなければ nil）
      def encode_char(ch)
        b = T.encode_cp(ch.ord)
        b&.pack('C*')
      end

      # 1 文字の CP932 のバイト数（1 か 2）。表せない文字は nil
      def char_width(ch)
        T.width_cp(ch.ord)
      end

      # data[index..] の先頭の 1 文字。戻りは [文字 か nil, 使うバイト数]
      def decode_at(data, index)
        c, n = T.decode_at(data.bytes, index)
        [c.nil? ? nil : [c].pack('U'), n]
      end
    end

    # IBM の EBCDIC。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。漢字混在の表はシフトコード（0E で入り 0F で戻る）
    module Ebcdic
      module_function

      # on_error 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす
      def encode(s, ccsid, on_error)
        c = CT.ebcdic_codec(ccsid)
        raise B.invalid(nil, '変換できない文字の扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(on_error)

        c.encode(s, on_error)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_EBCDIC_ENCODE, [s, ccsid, on_error])
        raise
      end

      # on_error 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
      def decode(data, ccsid, on_error)
        c = CT.ebcdic_codec(ccsid)
        raise B.invalid(nil, '読めないバイトの扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(on_error)

        c.decode(data.bytes, on_error)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_EBCDIC_DECODE, [data, ccsid, on_error])
        raise
      end

      # 変換できない最初の文字の位置。無ければ -1
      def find_unconvertible(s, ccsid)
        c = CT.ebcdic_codec(ccsid)
        cps = s.codepoints
        i = 0
        while i < cps.length
          r = c.find(cps, i)
          return i if r.nil?

          i += r[0]
        end
        -1
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_EBCDIC_FIND_UNCONVERTIBLE, [s, ccsid])
        raise
      end

      # EBCDIC として読めるか（シフトの閉じ忘れも誤り）
      def is_valid(data, ccsid)
        c = CT.ebcdic_codec(ccsid)
        begin
          c.decode(data.bytes, 0)
          true
        rescue B::Error
          false
        end
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_EBCDIC_IS_VALID, [data, ccsid])
        raise
      end
    end

    # 利用者の変換表。書き方: so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1
    # （s: は 1 バイト・d: は 2 バイト。|1 は Unicode→バイトだけ・|3 はバイト→Unicode だけ。省略は往復）。誤りは !INVALID@table:何番目
    module Custom
      module_function

      # 表を読んで検査し、変換の項目数（so・si を除く）を返す
      def check_table(table)
        CT.parse_custom(table)
        (table.empty? ? [] : table.split(';', -1)).count { |it| !(it.start_with?('so=') || it.start_with?('si=')) }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CUSTOM_CHECK_TABLE, [table])
        raise
      end

      # on_error 0 エラー・1 代わりの文字（3F）・2 読み飛ばす
      def encode(s, table, on_error)
        c = CT.parse_custom(table)
        raise B.invalid(nil, '変換できない文字の扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(on_error)

        c.encode(s, on_error)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CUSTOM_ENCODE, [s, table, on_error])
        raise
      end

      # on_error 0 エラー・1 U+FFFD・2 読み飛ばす
      def decode(data, table, on_error)
        c = CT.parse_custom(table)
        raise B.invalid(nil, '読めないバイトの扱いが不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(on_error)

        c.decode(data.bytes, on_error)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CUSTOM_DECODE, [data, table, on_error])
        raise
      end
    end
  end
end
