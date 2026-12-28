# frozen_string_literal: true

require_relative 'ebcdic_data'

module HikariKit
  module CharEncoding
    # 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。
    # sentries は [[バイト, コードポイントの配列, 印]]、dentries は [[2 バイトのコード, コードポイントの配列, 印]]。
    # 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は nil（シフトなし）か 1 バイト。
    class Codec
      B = HikariKit::Bizcore
      SUBCHAR = 0x3F
      FFFD = 0xFFFD
      MAX_TABLE = 100_000

      attr_reader :stateful

      def initialize(sentries, dentries, so, si)
        @so = so
        @si = si
        @stateful = !so.nil?
        @sdec = {}
        @senc = {}
        @ddec = {}
        @denc = {}
        sentries.each do |b, cps, flag|
          @sdec[b] = cps if [0, 3].include?(flag) && !@sdec.key?(b)
          put(@senc, cps, b, flag) if [0, 1].include?(flag)
        end
        dentries.each do |code, cps, flag|
          @ddec[code] = cps if [0, 3].include?(flag) && !@ddec.key?(code)
          put(@denc, cps, code, flag) if [0, 1].include?(flag)
        end
        @maxseq = ((@senc.keys + @denc.keys).map(&:length) + [1]).max
        @leads = @ddec.keys.to_h { |c| [c >> 8, true] }
      end

      def put(enc, cps, code, flag)
        old = enc[cps]
        enc[cps] = [code, flag] if old.nil? || (flag.zero? && old[1] != 0) || (flag == old[1] && code < old[0])
      end

      def encode_one(key)
        v = @senc[key]
        return ['S', v[0]] unless v.nil?

        v = @denc[key]
        return ['D', v[0]] unless v.nil?

        nil
      end

      # cps（コードポイントの配列）の i の先頭から変換できる最長の並び → [長さ, 種類, コード]。無ければ nil
      def find(cps, i)
        (@maxseq >= 2 ? [2, 1] : [1]).each do |length|
          next unless i + length <= cps.length

          r = encode_one(cps[i, length])
          return [length, r[0], r[1]] unless r.nil?
        end
        nil
      end

      # on_error 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす
      def encode(s, on_error)
        cps = s.codepoints
        out = []
        shifted = false
        i = 0
        while i < cps.length
          r = find(cps, i)
          if r.nil?
            raise B.invalid(i.to_s, error_code: ErrorCodes::CHAR_NOT_CONVERTIBLE) if on_error.zero?

            if on_error == 1
              if shifted
                out << @si
                shifted = false
              end
              out << SUBCHAR
            end
            i += 1
            next
          end
          length, kind, code = r
          if kind == 'S'
            if shifted
              out << @si
              shifted = false
            end
            out << code
          else
            if @stateful && !shifted
              out << @so
              shifted = true
            end
            out << (code >> 8) << (code & 0xFF)
          end
          i += length
        end
        out << @si if shifted
        out.pack('C*')
      end

      # on_error 0 エラー・1 U+FFFD・2 読み飛ばす。d はバイトの配列
      def decode(d, on_error)
        out = []
        shifted = false
        i = 0
        n = d.length
        bad = lambda do |pos, length|
          raise B.invalid(pos.to_s, error_code: ErrorCodes::BAD_BYTES) if on_error.zero?

          out << FFFD if on_error == 1
          length
        end
        while i < n
          b = d[i]
          if @stateful
            if !shifted && b == @so
              shifted = true
              i += 1
              next
            end
            if b == @si
              shifted = false
              i += 1
              next
            end
          end
          if shifted || (!@stateful && @leads.key?(b) && !@sdec.key?(b))
            if i + 1 >= n
              i += bad.call(i, 1)
              next
            end
            cps = @ddec[(b << 8) | d[i + 1]]
            if cps.nil?
              i += bad.call(i, 2)
            else
              out.concat(cps)
              i += 2
            end
            next
          end
          cps = @sdec[b]
          if cps.nil?
            i += bad.call(i, 1)
          else
            out.concat(cps)
            i += 1
          end
        end
        raise B.invalid(n.to_s, error_code: ErrorCodes::BAD_BYTES) if shifted && on_error.zero?

        out.pack('U*')
      end
    end

    # EBCDIC の表（ebcdic_data.rb）と利用者の変換表
    module CodecTables
      B = HikariKit::Bizcore
      CCSIDS = [37, 290, 930, 939, 1390, 1399].freeze
      HEXDIGITS = /\A[0-9a-fA-F]+\z/.freeze
      MAX_TABLE = Codec::MAX_TABLE
      EB = []
      CODECS = {}
      CUSTOM_CACHE = {}

      module_function

      def parse_cps(tok)
        tok.split('+').map { |x| x.to_i(16) }
      end

      def build_ebcdic
        sb = {}
        db = {}
        cc = {}
        cur = nil
        delta_seen = {}
        EbcdicData::TEXT.split("\n").each do |line|
          next if line.empty? || line.start_with?('#')

          if line.start_with?('[')
            close = line.index(']')
            kind, num = line[1...close].split[0, 2]
            rest = line[(close + 1)..].split
            cur = [kind, num.to_i]
            case kind
            when 'sbcs'
              sb[cur[1]] = []
            when 'dbcs'
              if cur[1] == 930
                db[930] = {}
              else
                db[1390] = db[930].transform_values(&:dup)
                delta_seen = {}
              end
            else
              cc[num.to_i] = rest.to_h { |x| x.split('=', 2) }
            end
            next
          end
          if cur[0] == 'sbcs'
            a, b, f = line.split
            sb[cur[1]] << [a.to_i(16), parse_cps(b), f.to_i]
            next
          end
          m = db[cur[1]]
          if line.start_with?('-')
            m.delete(line[1..].to_i(16))
            next
          end
          a, b, n, f = line.split
          code = a.to_i(16)
          cps = parse_cps(b)
          n = n.to_i
          f = f.to_i
          n.times do |k|
            c = code + k
            if cur[1] == 1390 && !delta_seen.key?(c)
              delta_seen[c] = true
              m[c] = []
            end
            (m[c] ||= []) << [cps.map { |x| x + k }, f]
          end
        end
        [sb, db, cc]
      end

      # CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）。最初に使うときに表を読む
      def ebcdic_codec(ccsid)
        raise B.invalid(nil, 'CCSID が不正です', error_code: ComErrorCodes::BAD_ENUM) unless CCSIDS.include?(ccsid)

        c = CODECS[ccsid]
        if c.nil?
          EB << build_ebcdic if EB.empty?
          sb, db, cc = EB[0]
          spec = cc[ccsid]
          dn = spec['dbcs']
          dent = []
          unless dn == '-'
            db[dn.to_i].each do |code, lst|
              lst.each { |cps, f| dent << [code, cps, f] }
            end
          end
          c = Codec.new(sb[spec['sbcs'].to_i], dent, dn == '-' ? nil : 0x0E, dn == '-' ? nil : 0x0F)
          CODECS[ccsid] = c
        end
        c
      end

      def hex(tok, n)
        return nil if tok.length != n || !HEXDIGITS.match?(tok)

        tok.to_i(16)
      end

      # 利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）
      def parse_custom(table)
        c = CUSTOM_CACHE[table]
        if c.nil?
          c = parse_custom_uncached(table)
          CUSTOM_CACHE.clear if CUSTOM_CACHE.length > 16
          CUSTOM_CACHE[table] = c
        end
        c
      end

      # 書き方: so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1。誤りは !INVALID@table:何番目（1 始まり）
      def parse_custom_uncached(table)
        items = table.empty? ? [] : table.split(';', -1)
        raise B.range_error('変換表の項目が多すぎます', error_code: ErrorCodes::TABLE_TOO_LARGE) if items.length > MAX_TABLE

        so = nil
        si = nil
        sent = []
        dent = []
        seen_s = {}
        seen_d = {}
        items.each_with_index do |item, idx|
          where = "table:#{idx + 1}"
          if item.start_with?('so=') || item.start_with?('si=')
            v = hex(item[3..], 2)
            raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if v.nil?

            if item[0, 2] == 'so'
              raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) unless so.nil?

              so = v
            else
              raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) unless si.nil?

              si = v
            end
            next
          end
          raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if item.length < 3 || item[1] != ':' || !%w[s d].include?(item[0]) || !item.include?('=')

          kind = item[0]
          left, right = item[2..].split('=', 2)
          left ||= ''
          right ||= ''
          flag = 0
          if right.include?('|')
            right, fl = right.split('|', 2)
            right ||= ''
            raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) unless %w[0 1 3].include?(fl)

            flag = fl.to_i
          end
          code = hex(left, kind == 's' ? 2 : 4)
          raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if code.nil? || !right.start_with?('U+')

          cps = []
          B.split_all(right[2..], '+').each do |h|
            v = h.length >= 4 && h.length <= 6 ? hex(h, h.length) : nil
            raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if v.nil? || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)

            cps << v
          end
          raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if cps.length > 2

          seen = kind == 's' ? seen_s : seen_d
          if [0, 3].include?(flag)
            raise B.invalid(where, error_code: ErrorCodes::BAD_CONVERSION_TABLE) if seen.key?(code)

            seen[code] = true
          end
          (kind == 's' ? sent : dent) << [code, cps, flag]
        end
        raise B.invalid('table:so', error_code: ErrorCodes::BAD_CONVERSION_TABLE) if so.nil? != si.nil? || (!so.nil? && so == si)

        sbytes = sent.to_h { |b, _, _| [b, true] }
        raise B.invalid('table:so', error_code: ErrorCodes::BAD_CONVERSION_TABLE) if !so.nil? && (sbytes.key?(so) || sbytes.key?(si))

        if so.nil?
          leads = dent.map { |c, _, _| c >> 8 }
          raise B.invalid('table:lead', error_code: ErrorCodes::BAD_CONVERSION_TABLE) if leads.any? { |l| sbytes.key?(l) }
        end
        Codec.new(sent, dent, so, si)
      end
    end
  end
end
