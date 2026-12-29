# frozen_string_literal: true

# hiercode.code: 階層コード。コードの定義は spec（widths・sep・pad・chars）。

require 'set'
require_relative '../bizcore'
require_relative '../tree'

require_relative '../bizcore/py'

module HikariKit
  module Hiercode
    module CodeLib
      Bz = HikariKit::Bizcore
      Sc = HikariKit::Bizcore::Scaled
      TreeLoad = HikariKit::Tree::LoadLib

      SEPS = ['', '-', '.', '/', '_', ':']
      HC_KNOWN = ['widths', 'sep', 'pad', 'chars']
      LEVEL_MAX = 8
      WIDTH_MAX = 6
      TOTAL_MAX = 24
      ALNUM = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'
      class Cfg_
        attr_accessor :w, :sep, :pad, :alnum, :K
      end

      def self._cfg(spec)
        sp = Bz.parse_spec(spec, HC_KNOWN, ['widths'])
        c = Cfg_.new()
        ws = Bz::Py.split(sp['widths'], ',')
        if !ws.all? { |w| w.length == 1 && '0' <= w && w <= '9' } || ws.length > LEVEL_MAX
          raise Bz.invalid('widths', 'widths の書き方が不正です', error_code: ErrorCodes::BAD_WIDTHS)
        end
        c.w = ws.map { |w| Bz::Py.int(w) }
        if c.w.min < 1 || c.w.max > WIDTH_MAX || c.w.sum > TOTAL_MAX
          raise Bz.invalid('widths', 'widths の範囲が不正です', error_code: ErrorCodes::BAD_WIDTHS)
        end
        c.sep = sp.fetch('sep', '')
        if !SEPS.include?(c.sep)
          raise Bz.invalid('sep', 'sep が不正です', error_code: ErrorCodes::BAD_SEP)
        end
        c.pad = Bz.spec_int(sp, 'pad', 0, 1, 0)
        ch = sp.fetch('chars', 'digit')
        if !['digit', 'alnum'].include?(ch)
          raise Bz.invalid('chars', 'chars は digit か alnum です', error_code: ErrorCodes::BAD_CHARS)
        end
        c.alnum = ch == 'alnum'
        c.K = c.w.length
        return c
      end

      def self._okseg(s, w, c)
        if s.length != w
          return false
        end
        for ch in Bz::Py.iter(s)
          if c.alnum
            if !ALNUM.include?(ch)
              return false
            end
          elsif !('0' <= ch && ch <= '9')
            return false
          end
        end
        return true
      end

      # コード → 段ごとの文字列のリスト。誤りは !INVALID。
      def self._parse_code(code, c)
        if code == ''
          raise Bz.invalid(nil, 'コードが空です', error_code: ErrorCodes::CODE_EMPTY)
        end
        if c.sep != ''
          parts = Bz::Py.split(code, c.sep)
        else
          n = code.length
          tot = 0
          cuts = []
          for w in c.w
            tot += w
            cuts << tot
          end
          if c.pad == 1
            if n != tot
              raise Bz.invalid(nil, 'コードの長さが不正です', error_code: ErrorCodes::BAD_CODE_LENGTH)
            end
            l_u = c.K
          else
            if !cuts.include?(n)
              raise Bz.invalid(nil, 'コードの長さが不正です', error_code: ErrorCodes::BAD_CODE_LENGTH)
            end
            l_u = cuts.index(n) + 1
          end
          parts = []
          pos = 0
          for i in (0...l_u)
            parts << Bz::Py.slice(code, pos, pos + c.w[i])
            pos += c.w[i]
          end
        end
        if c.pad == 1
          if parts.length != c.K
            raise Bz.invalid(nil, '段の数が不正です', error_code: ErrorCodes::BAD_LEVEL_COUNT)
          end
        elsif parts.length > c.K
          raise Bz.invalid(nil, '段の数が不正です', error_code: ErrorCodes::BAD_LEVEL_COUNT)
        end
        for s, i in parts.each_with_index
          if !CodeLib._okseg(s, c.w[i], c)
            raise Bz.invalid(nil, '段の書き方が不正です', error_code: ErrorCodes::BAD_SEGMENT)
          end
        end
        zero = c.w.map { |w| '0' * w }
        segs = parts.dup
        if c.pad == 1
          while !segs.empty? && segs[-1] == zero[segs.length - 1]
            segs.pop
          end
        end
        if segs.empty?
          raise Bz.invalid(nil, 'コードが全部 0 です', error_code: ErrorCodes::ZERO_SEGMENT)
        end
        for s, i in segs.each_with_index
          if s == zero[i]
            raise Bz.invalid(nil, '段が 0 です', error_code: ErrorCodes::ZERO_SEGMENT)
          end
        end
        return segs
      end

      def self._fmt_code(segs, c)
        parts = Bz::Py.iter(segs).to_a.dup
        if c.pad == 1
          parts += (parts.length...c.K).map { |i| '0' * c.w[i] }
        end
        return parts.join(c.sep)
      end

      def self._segval(s, c)
        return c.alnum ? Bz::Py.int(s, 36) : Bz::Py.int(s)
      end

      def self._segstr(v, w, c)
        if v < 1  # nocov: 呼び出し側の段の番号は 1 以上
          raise Bz.invalid(nil, '段の番号は 1 以上です', error_code: ErrorCodes::BAD_SEGMENT)  # nocov: 同上
        end
        if c.alnum
          digs = []
          x = v
          while Bz::Py.t(x)
            digs << ALNUM[x % 36]
            x /= 36
          end
          s = digs.reverse.join('')
        else
          s = v.to_s
        end
        if s.length > w
          raise Bz.range_error('段の桁数に入りません', error_code: ErrorCodes::SEGMENT_OVERFLOW)
        end
        return s.rjust(w, '0')
      end

      # 階層コード（hiercode.code.*）。
      class HierCode
        def self.validate(code, spec)
          c = CodeLib._cfg(spec)
          begin
            CodeLib._parse_code(code, c)
            return true
          rescue Bz::Error => e
            raise unless e.kind == :invalid && e.where.nil?  # nocov: _parse_code が出すのは場所なしの !INVALID だけ

            return false
          end
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_VALIDATE, [code, spec])
          raise
        end

        def self.level(code, spec)
          c = CodeLib._cfg(spec)
          return CodeLib._parse_code(code, c).length
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_LEVEL, [code, spec])
          raise
        end

        def self.segments(code, spec)
          c = CodeLib._cfg(spec)
          return CodeLib._parse_code(code, c)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_SEGMENTS, [code, spec])
          raise
        end

        def self.join(segments, spec)
          c = CodeLib._cfg(spec)
          segs = Sc.need_list(segments)
          if segs.empty? || segs.length > c.K
            raise Bz.invalid(nil, '段の数が不正です', error_code: ErrorCodes::BAD_LEVEL_COUNT)
          end
          for s, i in segs.each_with_index
            if !CodeLib._okseg(s, c.w[i], c) || s == '0' * c.w[i]
              raise Bz.invalid(nil, '段の書き方が不正です', error_code: ErrorCodes::BAD_SEGMENT)
            end
          end
          return CodeLib._fmt_code(segs, c)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_JOIN, [segments, spec])
          raise
        end

        def self.parent(code, spec)
          c = CodeLib._cfg(spec)
          segs = CodeLib._parse_code(code, c)
          if segs.length == 1
            return nil
          end
          return CodeLib._fmt_code(Bz::Py.slice(segs, nil, -1), c)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_PARENT, [code, spec])
          raise
        end

        def self.ancestors(code, spec)
          c = CodeLib._cfg(spec)
          segs = CodeLib._parse_code(code, c)
          return (segs.length - 1).step(0 + 1, -1).map { |k| CodeLib._fmt_code(Bz::Py.slice(segs, nil, k), c) }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_ANCESTORS, [code, spec])
          raise
        end

        def self.is_ancestor(a, b, spec)
          c = CodeLib._cfg(spec)
          sa, sb = CodeLib._parse_code(a, c), CodeLib._parse_code(b, c)
          return (sa.length < sb.length && Bz::Py.slice(sb, nil, sa.length) == sa)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_IS_ANCESTOR, [a, b, spec])
          raise
        end

        def self.sort(codes, spec)
          c = CodeLib._cfg(spec)
          cs = Sc.need_list(codes)
          keyed = cs.each_with_index.map { |x, i| [CodeLib._parse_code(x, c), i, x] }
          keyed.replace(Bz::Py.sorted(keyed, ->(t) { [t[0], t[1]] }, false))
          return keyed.map { |t| t[2] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_SORT, [codes, spec])
          raise
        end

        def self.to_table(codes, spec)
          c = CodeLib._cfg(spec)
          cs = Sc.need_list(codes)
          out = []
          for x in cs
            segs = CodeLib._parse_code(x, c)
            out << [x, (segs.length > 1) ? CodeLib._fmt_code(Bz::Py.slice(segs, nil, -1), c) : '']
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_TO_TABLE, [codes, spec])
          raise
        end

        def self.from_table(table, spec)
          c = CodeLib._cfg(spec)
          t = TreeLoad.load(Sc.need_rows(table))
          out = []
          stack = []
          for i in (t.roots.length - 1).step(-1 + 1, -1)
            stack << [t.roots[i], i + 1, []]
          end
          while !stack.empty?
            k, no, psegs = stack.pop
            l_u = psegs.length + 1
            if l_u > c.K
              raise Bz.range_error('段の数が多すぎます', error_code: ErrorCodes::TOO_MANY_LEVELS)
            end
            segs = psegs + [CodeLib._segstr(no, c.w[l_u - 1], c)]
            out << [k, CodeLib._fmt_code(segs, c)]
            ch = t.kids[k]
            for i in (ch.length - 1).step(-1 + 1, -1)
              stack << [ch[i], i + 1, segs]
            end
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_FROM_TABLE, [table, spec])
          raise
        end

        def self.next_sibling(codes, parent, spec, fill)
          c = CodeLib._cfg(spec)
          if fill < 0 || fill > 1
            raise Bz.invalid(nil, 'fill は 0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
          end
          cs = Sc.need_list(codes).map { |x| CodeLib._parse_code(x, c) }
          psegs = (parent == '') ? [] : CodeLib._parse_code(parent, c)
          l_u = psegs.length + 1
          if l_u > c.K
            raise Bz.range_error('段の数が多すぎます', error_code: ErrorCodes::TOO_MANY_LEVELS)
          end
          used = Set.new
          for s in cs
            if s.length == l_u && Bz::Py.slice(s, nil, l_u - 1) == psegs
              used.add(CodeLib._segval(s[-1], c))
            end
          end
          if fill == 0
            v = (!used.empty? ? used.max : 0) + 1
          else
            v = 1
            while used.include?(v)
              v += 1
            end
          end
          return CodeLib._fmt_code(psegs + [CodeLib._segstr(v, c.w[l_u - 1], c)], c)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_CODE_NEXT_SIBLING, [codes, parent, spec, fill])
          raise
        end
      end
    end
  end
end
