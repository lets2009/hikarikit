# frozen_string_literal: true

module HikariKit
  module TextCheck
    B = HikariKit::Bizcore
    SPACE_FULL = 0x3000
    SPACE_HALF = 0x20
    BOM_CHAR = "﻿"
    WS_SPACES = [0x20, 0x3000, 0xA0, 0x09].to_h { |c| [c, true] }.freeze
    WS_ALL = ([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000] +
              (0x2000...0x200B).to_a).to_h { |c| [c, true] }.freeze
    INVISIBLE = ([0xAD, 0x061C, 0x180E, 0xFEFF] + (0x200B...0x2010).to_a + (0x202A...0x202F).to_a +
                 (0x2060...0x2065).to_a + (0x2066...0x2070).to_a).to_h { |c| [c, true] }.freeze
    ATEXT = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!\#$%&'*+-/=?^_`{|}~".freeze
    LABEL = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-'

    # 文字の検査。is_* は空の文字列なら false。位置を返す関数は、無ければ -1。flags は足し合わせる整数（決めたビット以外は !INVALID）
    module Kind
      module_function

      def zkana?(o)
        (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE)
      end

      def hkana?(o)
        o >= 0xFF66 && o <= 0xFF9F
      end

      def hira?(o)
        (o >= 0x3041 && o <= 0x3096) || [0x309D, 0x309E, 0x30FC].include?(o)
      end

      def flags_ok(flags, mx)
        raise B.invalid(nil, 'flags が不正です', error_code: ErrorCodes::BAD_FLAGS) if flags.negative? || flags > mx
      end

      def alnum_ch?(o, width, letters)
        half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)))
        full = (o >= 0xFF10 && o <= 0xFF19) || (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)))
        return half if width.zero?
        return full if width == 1

        half || full
      end

      # CP932 の 2 バイトのコード（無い・1 バイト文字は nil）
      def code_of(c)
        b = HikariKit::CharEncoding::Cp932.encode_char(c)
        return nil if b.nil? || b.bytesize != 2

        (b.getbyte(0) << 8) | b.getbyte(1)
      end

      def level_of(c)
        o = c.ord
        return 0 if o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)

        code = code_of(c)
        return -1 if code.nil?

        lead = code >> 8
        trail = code & 0xFF
        row = (lead - (lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + (trail >= 0x9F ? 1 : 0)
        return 1 if row >= 1 && row <= 8
        return 2 if row >= 16 && row <= 47
        return 3 if row >= 48 && row <= 84

        4
      end

      def ctl?(o, flags)
        return true if (flags & 1) != 0 && ((o >= 0 && o <= 0x1F && ![9, 10, 13].include?(o)) || o == 0x7F || (o >= 0x80 && o <= 0x9F))
        return true if (flags & 2) != 0 && [9, 10, 13].include?(o)
        return true if (flags & 4) != 0 && INVISIBLE.key?(o)
        return true if (flags & 8) != 0 && ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD))

        false
      end

      def postal_digits(s, style)
        raise B.invalid(nil, '形の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(style)

        if s.length == 8 && s[3] == '-' && [0, 2].include?(style)
          d = s[0, 3] + s[4..]
        elsif s.length == 7 && [1, 2].include?(style)
          d = s
        else
          return nil
        end
        d.match?(/\A[0-9]+\z/) ? d : nil
      end

      # 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す
      def is_zenkaku_kana(s, flags)
        flags_ok(flags, 3)
        return false if s.empty?

        s.each_codepoint do |o|
          next if zkana?(o)
          next if (flags & 1) != 0 && [SPACE_FULL, SPACE_HALF].include?(o)
          next if (flags & 2) != 0 && o == 0x30FB

          return false
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_ZENKAKU_KANA, [s, flags])
        raise
      end

      # 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）
      def is_hankaku_kana(s, flags)
        flags_ok(flags, 7)
        return false if s.empty?

        s.each_codepoint do |o|
          next if hkana?(o)
          next if (flags & 1) != 0 && o == SPACE_HALF
          next if (flags & 2) != 0 && o == 0xFF65
          next if (flags & 4) != 0 && o >= 0xFF61 && o <= 0xFF64

          return false
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_HANKAKU_KANA, [s, flags])
        raise
      end

      # 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）
      def is_hiragana(s, flags)
        flags_ok(flags, 3)
        return false if s.empty?

        s.each_codepoint do |o|
          next if hira?(o)
          next if (flags & 1) != 0 && [SPACE_FULL, SPACE_HALF].include?(o)
          next if (flags & 2) != 0 && o == 0x30FB

          return false
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_HIRAGANA, [s, flags])
        raise
      end

      # 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも
      def is_alnum(s, width)
        raise B.invalid(nil, '幅の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(width)

        !s.empty? && s.codepoints.all? { |o| alnum_ch?(o, width, true) }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_ALNUM, [s, width])
        raise
      end

      # 数字だけ。width は is_alnum と同じ
      def is_digits(s, width)
        raise B.invalid(nil, '幅の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(width)

        !s.empty? && s.codepoints.all? { |o| alnum_ch?(o, width, false) }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_DIGITS, [s, width])
        raise
      end

      # 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1
      def find_platform_dependent(s)
        s.each_char.with_index do |c, i|
          code = code_of(c)
          return i if !code.nil? && [0x87, 0xFA, 0xFB, 0xFC].include?(code >> 8)
        end
        -1
      end

      # 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い
      def jis_level(ch)
        raise B.invalid(nil, '1 文字ではありません', error_code: ErrorCodes::NOT_ONE_CHAR) if ch.length != 1

        level_of(ch)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_JIS_LEVEL, [ch])
        raise
      end

      # 全部が JIS X 0208 の字。max_level 1 は第 1 水準まで・2 は第 2 水準まで。single_byte が true なら半角（ASCII・半角カナ）も許す
      def is_jis_x0208(s, max_level, single_byte)
        raise B.invalid(nil, '水準が不正です', error_code: ErrorCodes::BAD_LEVEL) unless [1, 2].include?(max_level)
        return false if s.empty?

        s.each_char do |c|
          lv = level_of(c)
          if lv.zero?
            return false unless single_byte
          elsif [1, 2].include?(lv)
            next
          elsif lv == 3
            return false if max_level < 2
          else
            return false
          end
        end
        true
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_JIS_X0208, [s, max_level, single_byte])
        raise
      end

      # U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1
      def find_nonbmp(s)
        s.each_codepoint.with_index { |o, i| return i if o >= 0x10000 }
        -1
      end

      def count_nonbmp(s)
        s.each_codepoint.count { |o| o >= 0x10000 }
      end

      # flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1
      def find_control(s, flags)
        flags_ok(flags, 15)
        s.each_codepoint.with_index { |o, i| return i if ctl?(o, flags) }
        -1
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_FIND_CONTROL, [s, flags])
        raise
      end

      # 半角数字 3 桁＋4 桁。style 0 123-4567・1 1234567・2 どちらでも。実在は調べない
      def is_postal_code(s, style)
        !postal_digits(s, style).nil?
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_POSTAL_CODE, [s, style])
        raise
      end

      # どちらの形も受けて、hyphen が true なら 123-4567、false なら 1234567。形が違えば !INVALID
      def format_postal_code(s, hyphen)
        d = postal_digits(s, 2)
        raise B.invalid(nil, '郵便番号の形ではありません', error_code: ErrorCodes::BAD_POSTAL_FORMAT) if d.nil?

        hyphen ? "#{d[0, 3]}-#{d[3..]}" : d
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_FORMAT_POSTAL_CODE, [s, hyphen])
        raise
      end

      # 実務の簡易なメールアドレスの形。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す
      def is_email(s, legacy)
        return false if s.count('@') != 1 || s.length > 254

        local, domain = s.split('@', -1)
        return false unless local.length.between?(1, 64) && domain.length.between?(1, 253)

        local.each_char do |c|
          return false if c != '.' && !ATEXT.include?(c)
        end
        return false if !legacy && (local[0] == '.' || local[-1] == '.' || local.include?('..'))

        labels = domain.split('.', -1)
        return false if labels.length < 2

        labels.each do |lb|
          return false if !lb.length.between?(1, 63) || lb[0] == '-' || lb[-1] == '-'

          lb.each_char { |c| return false unless LABEL.include?(c) }
        end
        !labels[-1].match?(/\A[0-9]+\z/)
      end

      # カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも
      def is_kana_name(s, kind, sep)
        raise B.invalid(nil, '種類・区切りの番号が不正です', error_code: ComErrorCodes::BAD_ENUM) if ![0, 1, 2].include?(kind) || ![0, 1, 2].include?(sep)

        ok = %i[zkana? hkana? hira?][kind]
        part = ->(p) { !p.empty? && p.codepoints.all? { |o| send(ok, o) } }
        cps = s.codepoints
        spaces = cps.each_index.select { |i| [SPACE_HALF, SPACE_FULL].include?(cps[i]) }
        return [1, 2].include?(sep) && part.call(s) if spaces.empty?
        return false if spaces.length != 1 || sep == 1

        i = spaces[0]
        part.call(cps[0, i].pack('U*')) && part.call(cps[(i + 1)..].pack('U*'))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_KIND_IS_KANA_NAME, [s, kind, sep])
        raise
      end
    end
  end
end
