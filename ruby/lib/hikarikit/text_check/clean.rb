# frozen_string_literal: true

module HikariKit
  module TextCheck
    # 文字の整え。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部
    module Clean
      module_function

      def ws(scope)
        return WS_SPACES if scope.zero?
        return WS_ALL if scope == 1

        raise B.invalid(nil, '空白の範囲の番号が不正です', error_code: ComErrorCodes::BAD_ENUM)
      end

      # 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ
      def trim(s, scope, mode)
        w = ws(scope)
        raise B.invalid(nil, '取り除く側の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(mode)

        cps = s.codepoints
        a = 0
        b = cps.length
        a += 1 while [0, 1].include?(mode) && a < b && w.key?(cps[a])
        b -= 1 while [0, 2].include?(mode) && b > a && w.key?(cps[b - 1])
        cps[a...b].pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLEAN_TRIM, [s, scope, mode])
        raise
      end

      # 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す
      def squeeze_spaces(s, scope, keep)
        w = ws(scope)
        raise B.invalid(nil, '残し方の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1].include?(keep)

        cps = s.codepoints
        out = []
        i = 0
        while i < cps.length
          if w.key?(cps[i])
            j = i
            j += 1 while j < cps.length && w.key?(cps[j])
            out << (keep.zero? ? 0x20 : cps[i])
            i = j
          else
            out << cps[i]
            i += 1
          end
        end
        out.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLEAN_SQUEEZE_SPACES, [s, scope, keep])
        raise
      end

      # CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない
      def normalize_newline(s, style)
        raise B.invalid(nil, '改行の番号が不正です', error_code: ComErrorCodes::BAD_ENUM) unless [0, 1, 2].include?(style)

        nl = ["\r\n", "\n", "\r"][style]
        chars = s.chars
        out = []
        i = 0
        while i < chars.length
          c = chars[i]
          if c == "\r"
            out << nl
            i += chars[i + 1] == "\n" ? 2 : 1
          elsif c == "\n"
            out << nl
            i += 1
          else
            out << c
            i += 1
          end
        end
        out.join
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLEAN_NORMALIZE_NEWLINE, [s, style])
        raise
      end

      def has_bom(s)
        s.start_with?(BOM_CHAR)
      end

      def strip_bom(s)
        s.start_with?(BOM_CHAR) ? s[1..] : s
      end

      def add_bom(s)
        s.start_with?(BOM_CHAR) ? s : BOM_CHAR + s
      end

      # find_control と同じ種類の文字を取り除く
      def remove_control(s, flags)
        Kind.flags_ok(flags, 15)
        s.codepoints.reject { |o| Kind.ctl?(o, flags) }.pack('U*')
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CLEAN_REMOVE_CONTROL, [s, flags])
        raise
      end
    end
  end
end
