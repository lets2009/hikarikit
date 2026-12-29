# frozen_string_literal: true

require 'set'

module HikariKit
  module Text
    # 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
    #
    # 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
    # 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
    # +ext+ を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
    #
    # * 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
    # * 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
    # * 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
    # * それ以外の文字（漢字・、 。 , & など）は TextError。位置は TextError#index で分かる。
    module Zengin
      SMALL_FULL = 'ァィゥェォッャュョヮヵヶヰヱ'
      LARGE_FULL = 'アイウエオツヤユヨワカケイエ'
      SMALL_HALF = 'ｧｨｩｪｫｯｬｭｮ'
      LARGE_HALF = 'ｱｲｳｴｵﾂﾔﾕﾖ'
      DASHES = 'ーｰ-‐‑–—―−'
      private_constant :SMALL_FULL, :LARGE_FULL, :SMALL_HALF, :LARGE_HALF, :DASHES

      # 略語の種類。:corp（法人略語。かっこを付ける）・:office（営業所略語。かっこを付ける）・
      # :business（事業略語。かっこを付けない）
      CATEGORIES = %i[corp office business].freeze

      # 略語表の 1 行。category（種類）・name（正式名称の漢字）・kana（略語の半角カナ）。
      Abbreviation = Struct.new(:category, :name, :kana)

      module_function

      # 全銀フォーマット用の半角カナにする。使えない文字は TextError。
      def to_zengin(s, ext = false)
        convert(s, ext, 0)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZENGIN_TO_ZENGIN, [s, ext])
        raise
      end

      # 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列（ASCII-8BIT の String）で返す。
      def to_zengin_bytes(s, ext = false)
        z = to_zengin(s, ext)
        z.codepoints.map { |c| c < 0x80 ? c : c - 0xFF61 + 0xA1 }.pack('C*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZENGIN_TO_ZENGIN_BYTES, [s, ext])
        raise
      end

      def convert(s, ext, offset)
        sb = []
        s.each_char.with_index do |ch, idx|
          c = ch.ord
          if c >= 0xFF01 && c <= 0xFF5E
            c -= 0xFEE0
          elsif c == 0x3000
            c = 0x20
          end
          c -= 0x20 if c >= 0x61 && c <= 0x7A
          c = Kana.hira_to_kata(c)
          ch = [c].pack('U')
          if DASHES.include?(ch)
            sb << '-'
            next
          end
          if c == 0x30FB || c == 0xFF65
            sb << '.'
            next
          end
          if c == 0x5C || c == 0xA5 || c == 0xFFE5
            raise invalid(offset + idx, c) unless ext

            sb << '\\'
            next
          end
          if c == 0x300C
            c = 0xFF62
          elsif c == 0x300D
            c = 0xFF63
          end
          # 全角カナ: 大きい字にしてから半角へ
          if c == 0x30F8
            seq = "ｲﾞ" # ヸ → ｲﾞ
          elsif c == 0x30F9
            seq = "ｴﾞ" # ヹ → ｴﾞ
          else
            k = SMALL_FULL.index([c].pack('U'))
            c = LARGE_FULL[k].ord if k
            h = Kana.half_kana(c)
            seq = h || [c].pack('U')
          end
          seq.each_char do |x|
            k = SMALL_HALF.index(x)
            x = LARGE_HALF[k] if k
            raise invalid(offset + idx, c) unless allowed?(x, ext)

            sb << x
          end
        end
        sb.join
      end

      def allowed?(x, ext)
        o = x.ord
        return true if (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A)
        return true if x == ' ' || x == '(' || x == ')' || x == '-' || x == '.'
        return true if o >= 0xFF66 && o <= 0xFF9F && o != 0xFF70 # ｦ〜ﾝ ﾞ ﾟ

        ext && (x == '\\' || x == '/' || o == 0xFF62 || o == 0xFF63)
      end

      def invalid(index, c)
        TextError.new(index, "全銀フォーマットで使えない文字です: 位置 #{index} 「#{[c].pack('U')}」", error_code: ErrorCodes::CHAR_NOT_ZENGIN)
      end

      # ---- 口座名義の略語 --------------------------------------------------

      TABLE = [
        [:corp, '株式会社', 'カ'], [:corp, '有限会社', 'ユ'], [:corp, '合名会社', 'メ'], [:corp, '合資会社', 'シ'],
        [:corp, '合同会社', 'ド'], [:corp, '医療法人', 'イ'], [:corp, '医療法人社団', 'イ'], [:corp, '医療法人財団', 'イ'],
        [:corp, '社会医療法人', 'イ'], [:corp, '財団法人', 'ザイ'], [:corp, '一般財団法人', 'ザイ'],
        [:corp, '公益財団法人', 'ザイ'], [:corp, '社団法人', 'シヤ'], [:corp, '一般社団法人', 'シヤ'],
        [:corp, '公益社団法人', 'シヤ'], [:corp, '宗教法人', 'シユウ'], [:corp, '学校法人', 'ガク'],
        [:corp, '社会福祉法人', 'フク'], [:corp, '更生保護法人', 'ホゴ'], [:corp, '相互会社', 'ソ'],
        [:corp, '特定非営利活動法人', 'トクヒ'], [:corp, '独立行政法人', 'ドク'], [:corp, '地方独立行政法人', 'チドク'],
        [:corp, '中期目標管理法人', 'モク'], [:corp, '国立研究開発法人', 'ケン'], [:corp, '行政執行法人', 'シツ'],
        [:corp, '弁護士法人', 'ベン'], [:corp, '有限責任中間法人', 'チユウ'], [:corp, '無限責任中間法人', 'チユウ'],
        [:corp, '行政書士法人', 'ギヨ'], [:corp, '司法書士法人', 'シホウ'], [:corp, '税理士法人', 'ゼイ'],
        [:corp, '国立大学法人', 'ダイ'], [:corp, '公立大学法人', 'ダイ'], [:corp, '農事組合法人', 'ノウ'],
        [:corp, '管理組合法人', 'カンリ'], [:corp, '社会保険労務士法人', 'ロウム'],
        [:office, '営業所', 'エイ'], [:office, '出張所', 'シユツ'],
        [:business, '連合会', 'レン'], [:business, '共済組合', 'キヨウサイ'], [:business, '協同組合', 'キヨウクミ'],
        [:business, '生命保険', 'セイメイ'], [:business, '海上火災保険', 'カイジヨウ'], [:business, '火災海上保険', 'カサイ'],
        [:business, '健康保険組合', 'ケンポ'], [:business, '国民健康保険組合', 'コクホ'],
        [:business, '国民健康保険団体連合会', 'コクホレン'], [:business, '社会保険診療報酬支払基金', 'シヤホ'],
        [:business, '厚生年金基金', 'コウネン'], [:business, '従業員組合', 'ジユウクミ'], [:business, '労働組合', 'ロウクミ'],
        [:business, '生活協同組合', 'セイキヨウ'], [:business, '食糧販売協同組合', 'シヨクハンキヨウ'],
        [:business, '国家公務員共済組合連合会', 'コクキヨウレン'], [:business, '農業協同組合連合会', 'ノウキヨウレン'],
        [:business, '経済農業協同組合連合会', 'ケイザイレン'], [:business, '共済農業協同組合連合会', 'キヨウサイレン'],
        [:business, '漁業協同組合', 'ギヨキヨウ'], [:business, '漁業協同組合連合会', 'ギヨレン'],
        [:business, '公共職業安定所', 'シヨクアン'], [:business, '社会福祉協議会', 'シヤキヨウ'],
        [:business, '特別養護老人ホーム', 'トクヨウ'], [:business, '有限責任事業組合', 'ユウクミ']
      ].freeze
      private_constant :TABLE

      ABBREVIATIONS = TABLE.map do |cat, name, kana|
        Abbreviation.new(cat, name, convert(kana, false, 0)).freeze
      end.freeze

      # 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）
      BY_LENGTH = ABBREVIATIONS.each_with_index.sort_by { |a, i| [-a.name.length, i] }.map(&:first).freeze
      private_constant :BY_LENGTH

      # 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）。
      def abbreviations
        ABBREVIATIONS
      end

      # 正式名称（漢字）から略語を探す。無ければ nil。
      def find_abbreviation(name)
        ABBREVIATIONS.find { |a| a.name == name }
      end

      # 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
      #
      #   株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
      #   ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
      #
      # 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
      # 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら TextError。
      # 漢字の名称（商事 など）が残っていても TextError（名称部分はカナで渡す）。
      def account_name(s, ext = false)
        cps = s.codepoints
        start = 0
        fin = cps.length
        start += 1 while start < fin && space?(cps[start])
        fin -= 1 while fin > start && space?(cps[fin - 1])
        out = []
        used = Set.new
        buf_start = start
        after_abbrev = false
        i = start
        while i < fin
          hit = BY_LENGTH.find { |a| matches?(cps, i, fin, a.name) }
          if hit.nil?
            i += 1
            next
          end
          unless used.add?(hit.category)
            raise TextError.new(i, "同じ種類の略語が 2 回あります: 位置 #{i} 「#{hit.name}」", error_code: ErrorCodes::DUPLICATE_ABBREVIATION)
          end

          append_text(out, cps, buf_start, i, after_abbrev, true, ext)
          len = hit.name.length
          head = i == start
          tail = i + len == fin
          if hit.category == :business
            out << hit.kana
          elsif head
            out << hit.kana << ')'
          elsif tail
            out << '(' << hit.kana
          else
            out << '(' << hit.kana << ')'
          end
          i += len
          buf_start = i
          after_abbrev = true
        end
        append_text(out, cps, buf_start, fin, after_abbrev, false, ext)
        out.join
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_ZENGIN_ACCOUNT_NAME, [s, ext])
        raise
      end

      def space?(c)
        c == 0x20 || c == 0x3000
      end

      def matches?(cps, at, fin, word)
        w = word.codepoints
        return false if at + w.length > fin

        cps[at, w.length] == w
      end

      # cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす
      def append_text(out, cps, from, to, after_abbrev, before_abbrev, ext)
        from += 1 while after_abbrev && from < to && space?(cps[from])
        to -= 1 while before_abbrev && to > from && space?(cps[to - 1])
        out << convert(cps[from...to].pack('U*'), ext, from)
      end

      private_class_method :convert, :allowed?, :invalid, :space?, :matches?, :append_text
    end
  end
end
