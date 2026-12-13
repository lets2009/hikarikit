# frozen_string_literal: true

module HikariKit
  module Text
    # 全角⇔半角、ひらがな⇔カタカナの変換。
    #
    # どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア相当（𠮷 など）も壊さない。
    module Kana
      # 英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）
      ALNUM = 1
      # 英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）
      SYMBOL = 2
      # 空白（全角空白 U+3000 ⇔ 半角空白）
      SPACE = 4
      # カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）
      KANA = 8
      # 全部
      ALL = ALNUM | SYMBOL | SPACE | KANA

      # U+FF61〜U+FF9D の半角カナに対応する全角の文字
      FULL_OF_HALF =
        '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン'
      HALF_DAKUTEN = 0xFF9E # ﾞ
      HALF_HANDAKUTEN = 0xFF9F # ﾟ
      FULL_CODES = FULL_OF_HALF.codepoints.freeze
      private_constant :FULL_CODES

      module_function

      # 全角の文字（コードポイント）に対応する半角カナ（U+FF61〜U+FF9D、コードポイント）。無ければ 0。
      def half_of(full)
        i = FULL_CODES.index(full)
        i.nil? ? 0 : 0xFF61 + i
      end

      # 全角カナ（コードポイント）を半角にする。濁点つきは 2 文字。変換できなければ nil。
      def half_kana(c)
        h = half_of(c)
        return cps_to_s([h]) if h != 0

        case c
        when 0x30F4 then return "ｳﾞ" # ヴ → ｳﾞ
        when 0x30F7 then return "ﾜﾞ" # ヷ → ﾜﾞ
        when 0x30FA then return "ｦﾞ" # ヺ → ｦﾞ
        when 0x309B, 0x3099 then return cps_to_s([HALF_DAKUTEN]) # ゛ と結合用の濁点
        when 0x309C, 0x309A then return cps_to_s([HALF_HANDAKUTEN]) # ゜ と結合用の半濁点
        end
        # ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
        return cps_to_s([half_of(c - 1), HALF_DAKUTEN]) if c >= 0x30AC && c <= 0x30C9 && voiced_ka?(c)

        if c >= 0x30CF && c <= 0x30DD
          k = (c - 0x30CF) % 3
          base = c - k
          return cps_to_s([half_of(base), HALF_DAKUTEN]) if k == 1

          return cps_to_s([half_of(base), HALF_HANDAKUTEN]) # k == 0 の文字（ハ・ヒ・フ・ヘ・ホ）は上の half_of で返っている
        end
        nil
      end

      # カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
      def voiced_ka?(c)
        return (c - 0x30AB) % 2 == 1 if c <= 0x30C2

        c == 0x30C5 || c == 0x30C7 || c == 0x30C9
      end

      # 半角カナ＋濁点・半濁点（どちらもコードポイント）を 1 文字の全角にできればそのコードポイント、できなければ 0。
      def combine(half, mark)
        i = half - 0xFF61
        return 0 if i < 0 || i >= FULL_CODES.length

        full = FULL_CODES[i]
        if mark == HALF_DAKUTEN
          return 0x30F4 if full == 0x30A6 # ウ → ヴ
          return 0x30F7 if full == 0x30EF # ワ → ヷ
          return 0x30FA if full == 0x30F2 # ヲ → ヺ
          if (full >= 0x30AB && full <= 0x30C1 && (full - 0x30AB) % 2 == 0) ||
             full == 0x30C4 || full == 0x30C6 || full == 0x30C8
            return full + 1
          end
          return full + 1 if full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0
        elsif mark == HALF_HANDAKUTEN
          return full + 2 if full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0
        end
        0
      end

      # 全角 → 半角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ。
      def to_hankaku(s, flags)
        out = []
        s.each_char do |ch|
          c = ch.ord
          if c >= 0xFF01 && c <= 0xFF5E
            a = c - 0xFEE0
            alnum = alnum?(a)
            if (alnum && (flags & ALNUM) != 0) || (!alnum && (flags & SYMBOL) != 0)
              out << a.chr
              next
            end
          elsif c == 0x3000
            if (flags & SPACE) != 0
              out << ' '
              next
            end
          elsif (flags & KANA) != 0
            h = half_kana(c)
            if h
              out << h
              next
            end
          end
          out << ch
        end
        out.join
      end

      # 半角 → 全角。flags は ALNUM・SYMBOL・SPACE・KANA の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる。
      def to_zenkaku(s, flags)
        cps = s.codepoints
        out = []
        i = 0
        while i < cps.length
          c = cps[i]
          i += 1
          if c >= 0x21 && c <= 0x7E
            alnum = alnum?(c)
            if (alnum && (flags & ALNUM) != 0) || (!alnum && (flags & SYMBOL) != 0)
              out << cps_to_s([c + 0xFEE0])
              next
            end
          elsif c == 0x20
            if (flags & SPACE) != 0
              out << "　"
              next
            end
          elsif (flags & KANA) != 0 && c >= 0xFF61 && c <= 0xFF9D
            if i < cps.length
              m = cps[i]
              if m == HALF_DAKUTEN || m == HALF_HANDAKUTEN
                comb = combine(c, m)
                if comb != 0
                  out << cps_to_s([comb])
                  i += 1
                  next
                end
              end
            end
            out << cps_to_s([FULL_CODES[c - 0xFF61]])
            next
          elsif (flags & KANA) != 0 && c == HALF_DAKUTEN
            out << "゛"
            next
          elsif (flags & KANA) != 0 && c == HALF_HANDAKUTEN
            out << "゜"
            next
          end
          out << cps_to_s([c])
        end
        out.join
      end

      # ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない。
      def hiragana_to_katakana(s)
        cps_to_s(s.codepoints.map { |c| hira_to_kata(c) })
      end

      # カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま。
      def katakana_to_hiragana(s)
        cps_to_s(s.codepoints.map do |c|
          (c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE ? c - 0x60 : c
        end)
      end

      # ひらがな（コードポイント）をカタカナ（コードポイント）に。他はそのまま。
      def hira_to_kata(c)
        (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E ? c + 0x60 : c
      end

      def alnum?(a)
        (a >= 0x30 && a <= 0x39) || (a >= 0x41 && a <= 0x5A) || (a >= 0x61 && a <= 0x7A)
      end

      def cps_to_s(cps)
        cps.pack('U*')
      end
    end
  end
end
