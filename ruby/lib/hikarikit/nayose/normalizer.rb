# frozen_string_literal: true

module HikariKit
  # 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
  #
  # 表（幅・互換・旧字体・法人格・カナ）は Tables に埋め込んである。
  # String#unicode_normalize は使わない（全言語で同じ結果にするため）。
  # 文字は Unicode の符号位置で扱うので、𠮷 のような 4 バイトの文字も 1 文字。
  module Nayose
    # 英数字・記号は半角、カナは全角にそろえる
    WIDTH = 1
    # 囲み文字・単位記号・互換漢字などを分解する
    COMPAT = 2
    # 旧字体・異体字を標準の字にする
    KANJI = 4
    # 空白を取り除く
    SPACE = 8
    # 英字を大文字にそろえる
    CASE = 16
    # ハイフン・長音・ダッシュの類を 1 種類にそろえる
    HYPHEN = 32
    # 中黒・読点・括弧などの区切り記号を取り除く
    SYMBOL = 64
    # カナのゆれを吸収する
    KANA_LOOSE = 128
    # WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN
    STANDARD = 63
    # 全部
    LOOSE = 255

    # corp_mode：法人格はそのまま
    CORP_KEEP = 0
    # corp_mode：法人格を取り除く
    CORP_REMOVE = 1
    # corp_mode：法人格を正式名に統一する
    CORP_UNIFY = 2

    # 法人格の位置
    POSITION_NONE = 0
    POSITION_FRONT = 1
    POSITION_BACK = 2

    # company_parts の結果。type = 種類の番号（0 = なし）、position = 0 なし・1 前・2 後、body = 本体
    CompanyParts = Struct.new(:type, :position, :body)

    # 表の読み込み（読み込み時に 1 回だけ）
    module Data
      def self.hex_list(s)
        s.empty? ? [].freeze : s.split(' ').map { |x| x.to_i(16) }.freeze
      end

      def self.lines(chunks)
        chunks.flat_map { |c| c.split("\n") }.reject(&:empty?)
      end

      COMPAT_MAP = {}
      WIDE_MAP = {}
      NARROW_MAP = {}
      COMPOSE_MAP = {}
      KANJI_MAP = {}
      KANA_FIRST = {}
      KANA_SMALL = {}
      KANA_VOICE = {}

      lines(Tables::COMPAT).each do |line|
        f = line.split(';', -1)
        cp = f[0].to_i(16)
        to = hex_list(f[2])
        case f[1]
        when 'wide' then WIDE_MAP[cp] = to[0]
        when 'narrow' then NARROW_MAP[cp] = to[0]
        when 'compose' then COMPOSE_MAP[[to[0], to[1]]] = cp
        else COMPAT_MAP[cp] = to
        end
      end
      lines(Tables::KANJI).each do |line|
        f = line.split(';', -1)
        KANJI_MAP[f[0].to_i(16)] = f[1].to_i(16)
      end
      lines(Tables::KANA).each do |line|
        f = line.split(';', -1)
        m = { 'first' => KANA_FIRST, 'small' => KANA_SMALL }.fetch(f[0], KANA_VOICE)
        m[f[1].to_i(16)] = f[2].to_i(16)
      end

      SYMBOLS = '・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》'.codepoints.to_h { |c| [c, true] }.freeze
      HYPHENS = [0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70,
                 0x2500, 0x2501, 0xFE58, 0xFE63].to_h { |c| [c, true] }.freeze
      SPACES = ([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000] +
                (0x2000..0x200A).to_a).to_h { |c| [c, true] }.freeze
    end

    # 法人格の検出に使う形の一覧と、種類ごとの正式名（Data の後で作る）
    CORP_FORMAL = {}
    CORP_VARIANTS = [] # [検出用の形（符号位置の配列）, 種類, 位置 'A' 前後 / 'F' 前 / 'B' 後]

    class << self
      private

      # --- 部品（公開しない） ---

      def str(cps)
        cps.pack('U*')
      end

      def cps_of(s)
        s.codepoints
      end

      def check_flags(flags)
        raise NayoseError.new('flags は 0〜255', error_code: ErrorCodes::BAD_FLAGS) unless flags.is_a?(Integer) && flags >= 0 && flags <= 255
      end

      def kana?(c)
        (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA) ||
          (c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F)
      end

      def kanji?(c)
        (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF) ||
          (c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005
      end

      # --- normalize_text の各段 ---

      def compat(cps)
        out = []
        cps.each do |c|
          to = Data::COMPAT_MAP[c]
          to ? out.concat(to) : out << c
        end
        out
      end

      def width(cps)
        out = []
        cps.each do |c|
          w = Data::WIDE_MAP[c]
          if w
            out << w
            next
          end
          m = Data::NARROW_MAP[c]
          if m.nil?
            out << c
            next
          end
          if (c == 0xFF9E || c == 0xFF9F) && !out.empty?
            comp = Data::COMPOSE_MAP[[out[-1], c == 0xFF9E ? 0x3099 : 0x309A]]
            if comp
              out[-1] = comp
              next
            end
          end
          out << m
        end
        out
      end

      def kanji(cps)
        cps.map { |c| Data::KANJI_MAP.fetch(c, c) }
      end

      def hyphen(cps)
        out = []
        cps.each do |c|
          out << (Data::HYPHENS[c] ? (!out.empty? && kana?(out[-1]) ? 0x30FC : 0x2D) : c)
        end
        out
      end

      def loose_one(c)
        hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E
        c += 0x60 if hira
        c = Data::KANA_FIRST.fetch(c, c)
        c = Data::KANA_SMALL.fetch(c, c)
        c = Data::KANA_VOICE.fetch(c, c)
        c -= 0x60 if hira
        c
      end

      def loose(cps)
        out = []
        cps.each do |c|
          next if c == 0x30FC || (c >= 0x3099 && c <= 0x309C)

          out << loose_one(c)
        end
        out
      end

      def upper(cps)
        cps.map { |c| (c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A) ? c - 0x20 : c }
      end

      def normalize_cps(cps, flags)
        cps = compat(cps) if (flags & COMPAT) != 0
        cps = width(cps) if (flags & WIDTH) != 0
        cps = kanji(cps) if (flags & KANJI) != 0
        cps = hyphen(cps) if (flags & HYPHEN) != 0
        cps = loose(cps) if (flags & KANA_LOOSE) != 0
        cps = cps.reject { |c| Data::SYMBOLS[c] } if (flags & SYMBOL) != 0
        cps = cps.reject { |c| Data::SPACES[c] } if (flags & SPACE) != 0
        cps = upper(cps) if (flags & CASE) != 0
        cps
      end

      def trim(cps)
        a = 0
        b = cps.length
        a += 1 while a < b && Data::SPACES[cps[a]]
        b -= 1 while b > a && Data::SPACES[cps[b - 1]]
        cps[a...b]
      end

      def starts_with?(s, p)
        p.length <= s.length && s[0, p.length] == p
      end

      def ends_with?(s, p)
        p.length <= s.length && s[s.length - p.length, p.length] == p
      end

      public

      # 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
      # flags が 0〜255 でないとき NayoseError。
      def normalize_text(s, flags)
        check_flags(flags)
        str(normalize_cps(cps_of(s), flags))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_NAYOSE_NORMALIZE_TEXT, [s, flags])
        raise
      end

      # 旧字体・異体字を標準の字に置き換えるだけ
      def standard_kanji(s)
        str(kanji(cps_of(s)))
      end

      # 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。
      def company_parts(s)
        d = trim(normalize_cps(cps_of(s), COMPAT | WIDTH | KANJI))
        best_len = -1
        best_id = 0
        CORP_VARIANTS.each do |text, id, pos|
          next unless (pos == 'A' || pos == 'F') && starts_with?(d, text)

          if text.length > best_len || (text.length == best_len && id < best_id)
            best_len = text.length
            best_id = id
          end
        end
        if best_len >= 0
          return CompanyParts.new(best_id, POSITION_FRONT, str(trim(d[best_len..])))
        end

        CORP_VARIANTS.each do |text, id, pos|
          next unless (pos == 'A' || pos == 'B') && ends_with?(d, text)

          if text.length > best_len || (text.length == best_len && id < best_id)
            best_len = text.length
            best_id = id
          end
        end
        if best_len >= 0
          return CompanyParts.new(best_id, POSITION_BACK, str(trim(d[0, d.length - best_len])))
        end

        CompanyParts.new(0, POSITION_NONE, str(d))
      end

      # 会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
      # （flags に含まれていなくても本体に反映される）。corp_mode: 0 そのまま、1 取り除く、2 統一表記。
      # flags・corp_mode が範囲外のとき NayoseError。
      def normalize_company(s, flags, corp_mode)
        check_flags(flags)
        raise NayoseError.new('corp_mode は 0〜2', error_code: ComErrorCodes::BAD_ENUM) unless corp_mode.is_a?(Integer) && corp_mode >= 0 && corp_mode <= 2
        return normalize_text(s, flags) if corp_mode == CORP_KEEP

        p = company_parts(s)
        body = p.body
        if corp_mode == CORP_UNIFY && p.type != 0
          formal = str(CORP_FORMAL.fetch(p.type))
          body = p.position == POSITION_FRONT ? formal + body : body + formal
        end
        normalize_text(body, flags)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_NAYOSE_NORMALIZE_COMPANY, [s, flags, corp_mode])
        raise
      end

      # 個人の氏名のそろえ。前後の空白を取り除いてから normalize_text。
      def normalize_person(s, flags)
        check_flags(flags)
        str(normalize_cps(trim(cps_of(s)), flags))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_NAYOSE_NORMALIZE_PERSON, [s, flags])
        raise
      end

      # 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて normalize_text。
      def normalize_kana(s, flags)
        check_flags(flags)
        cps = cps_of(s).map { |c| (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E ? c + 0x60 : c }
        str(normalize_cps(cps, flags | WIDTH))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_NAYOSE_NORMALIZE_KANA, [s, flags])
        raise
      end

      # 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalize_text し、
      # 漢数字・丁目番地号・ヶ・ノ をそろえる。
      def normalize_address(s, flags)
        check_flags(flags)
        str(address_rules(normalize_cps(cps_of(s), flags | WIDTH | COMPAT | HYPHEN)))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_NAYOSE_NORMALIZE_ADDRESS, [s, flags])
        raise
      end

      private

      # --- 住所 ---

      KNUM = '〇一二三四五六七八九十百千'.codepoints.freeze
      KDIGITS = '〇一二三四五六七八九'.codepoints.freeze
      LIT_CHOME = '丁目'.codepoints.freeze
      LIT_BANCHI = '番地'.codepoints.freeze
      LIT_BAN = '番'.codepoints.freeze
      LIT_GO = '号'.codepoints.freeze
      LIT_KAI = '階'.codepoints.freeze

      def knum?(c)
        KNUM.include?(c)
      end

      def digit?(c)
        c >= 0x30 && c <= 0x39
      end

      def no_char?(c)
        c == 0x306E || c == 0x30CE || c == 0x4E4B # の ノ 之
      end

      def has?(t, i, lit)
        i + lit.length <= t.length && t[i, lit.length] == lit
      end

      def kunit(c)
        { 0x5341 => 10, 0x767E => 100, 0x5343 => 1000 }.fetch(c, 0) # 十 百 千
      end

      # 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ nil。
      def kanji_number(t, from, to)
        range = t[from...to]
        return range.map { |c| KDIGITS.index(c).to_s }.join unless range.any? { |c| kunit(c) != 0 }

        total = 0
        cur = -1
        last = 10_000
        range.each do |c|
          u = kunit(c)
          if u == 0
            return nil if cur != -1

            cur = KDIGITS.index(c)
          else
            return nil if u >= last

            total += (cur == -1 ? 1 : cur) * u
            cur = -1
            last = u
          end
        end
        total += cur if cur != -1
        total.to_s
      end

      def after_hyphen?(out)
        k = out.length
        k -= 1 while k > 0 && digit?(out[k - 1])
        k > 0 && out[k - 1] == 0x2D
      end

      def address_rules(t)
        # 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        out = []
        i = 0
        while i < t.length
          unless knum?(t[i])
            out << t[i]
            i += 1
            next
          end
          j = i
          j += 1 while j < t.length && knum?(t[j])
          conv = nil
          n = out.length
          after_no = n >= 2 && no_char?(out[n - 1]) &&
                     (out[n - 2] == 0x756A || # 番
                      (n >= 3 && out[n - 3] == 0x4E01 && out[n - 2] == 0x76EE) || # 丁目
                      (n >= 3 && out[n - 3] == 0x756A && out[n - 2] == 0x5730)) # 番地
          if after_no
            conv = kanji_number(t, i, j)
          elsif has?(t, j, LIT_CHOME) || has?(t, j, LIT_BANCHI) || has?(t, j, LIT_GO) || has?(t, j, LIT_KAI)
            conv = kanji_number(t, i, j)
          elsif has?(t, j, LIT_BAN) && !(j - i == 1 && t[i] == 0x5341)
            conv = kanji_number(t, i, j) if j + 1 < t.length && (digit?(t[j + 1]) || knum?(t[j + 1]))
          end
          if conv
            out.concat(conv.codepoints)
          else
            out.concat(t[i...j])
          end
          i = j
        end
        t = out

        # 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        out = []
        i = 0
        while i < t.length
          c = t[i]
          if i > 0 && digit?(t[i - 1])
            unit = if has?(t, i, LIT_CHOME) then LIT_CHOME
                   elsif has?(t, i, LIT_BANCHI) then LIT_BANCHI
                   elsif has?(t, i, LIT_BAN) then LIT_BAN
                   end
            if unit
              k = i + unit.length
              if k < t.length && digit?(t[k])
                out << 0x2D
                i = k
                next
              end
              if k + 1 < t.length && no_char?(t[k]) && digit?(t[k + 1])
                out << 0x2D
                i = k + 1
                next
              end
            end
            if no_char?(c) && i + 1 < t.length && digit?(t[i + 1])
              out << 0x2D
              i += 1
              next
            end
            if c == 0x53F7 && (i + 1 == t.length || (t[i + 1] != 0x5BA4 && after_hyphen?(out))) # 号 / 室
              i += 1
              next
            end
          end
          out << c
          i += 1
        end
        t = out

        # 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        out = []
        t.each_with_index do |c, idx|
          prev_k = idx > 0 && kanji?(t[idx - 1])
          next_k = idx + 1 < t.length && kanji?(t[idx + 1])
          out << if c == 0x30F6 || c == 0x3096 then 0x30B1 # ヶ ゖ → ケ
                 elsif c == 0x304C && prev_k && next_k then 0x30B1 # が
                 elsif no_char?(c) && prev_k && next_k then 0x30CE # ノ
                 else c
                 end
        end
        out
      end
    end

    # 法人格の表から、検出に使う形を作る
    wrap = ->(before, mid, after) { (before ? [before] : []) + mid + (after ? [after] : []) }
    Data.lines(Tables::CORP).each do |line|
      f = line.split(';', -1)
      id = f[0].to_i
      formal = Data.hex_list(f[1])
      CORP_FORMAL[id] = formal
      add = [[formal, 'A']]
      f[2].split('|').each { |sh| add << [wrap.call(0x28, Data.hex_list(sh), 0x29), 'A'] } unless f[2].empty?
      unless f[3].empty?
        z = Data.hex_list(f[3])
        add << [wrap.call(nil, z, 0x29), 'F']
        add << [wrap.call(0x28, z, nil), 'B']
      end
      add.each do |text, pos|
        CORP_VARIANTS << [normalize_cps(text, COMPAT | WIDTH | KANJI).freeze, id, pos]
      end
    end
    CORP_FORMAL.freeze
    CORP_VARIANTS.freeze
  end
end
