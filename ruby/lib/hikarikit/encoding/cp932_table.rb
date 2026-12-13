# frozen_string_literal: true

require_relative 'cp932_data'

module HikariKit
  module CharEncoding
    # CP932（Windows の Shift_JIS）の表と 1 文字の変換。表は cp932_data.rb（tools/embed_encoding.py の生成物）から読む。
    #
    # 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
    # 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→
    # IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う（Windows の変換と同じ）。
    module Cp932Table
      module_function

      def load_table
        dec = {}
        Cp932Data::TEXT.split("\n").each do |line|
          next if line.empty? || line.start_with?('#')

          a, b, n = line.split
          code = a.to_i(16)
          uni = b.to_i(16)
          n.to_i.times { |k| dec[code + k] = uni + k }
        end
        dec
      end

      def rank(code)
        a = code >> 8
        return 1 if a == 0x87
        return 2 if a >= 0xFA && a <= 0xFC
        return 3 if [0xED, 0xEE].include?(a)

        0
      end

      # 2 バイトのコード → Unicode の 1 文字（BMP）
      DEC = load_table.freeze
      # Unicode → 2 バイトのコード（同じ字は上の順で最初のもの）。順位の大きい・コードの大きいものから代入するので、最後に残るのは「順位が小さい・コードが小さい」もの
      ENC = begin
        enc = {}
        DEC.keys.sort_by { |c| [rank(c), c] }.reverse_each { |c| enc[DEC[c]] = c }
        enc.freeze
      end

      # 1 文字（コードポイント）→ バイトの配列（表せなければ nil）
      def encode_cp(o)
        return [o] if o < 0x80
        return [o - 0xFF61 + 0xA1] if o >= 0xFF61 && o <= 0xFF9F

        code = ENC[o]
        return nil if code.nil?

        [code >> 8, code & 0xFF]
      end

      # CP932 のバイト数（1 か 2）。表せない文字は nil
      def width_cp(o)
        return 1 if o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)

        ENC.key?(o) ? 2 : nil
      end

      def lead?(b)
        (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC)
      end

      def trail?(b)
        (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC)
      end

      # data（バイトの配列）の i の先頭の 1 文字を読む。戻りは [コードポイント か nil, 使うバイト数]。nil は読めない
      def decode_at(data, i)
        b = data[i]
        return [b, 1] if b < 0x80
        return [b - 0xA1 + 0xFF61, 1] if b >= 0xA1 && b <= 0xDF

        if lead?(b)
          return [nil, 1] if i + 1 >= data.length

          t = data[i + 1]
          return [nil, 1] unless trail?(t)

          u = DEC[(b << 8) | t]
          return [nil, 2] if u.nil?

          return [u, 2]
        end
        [nil, 1]
      end
    end
  end
end
