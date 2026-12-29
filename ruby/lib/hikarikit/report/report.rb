# frozen_string_literal: true

# report.break・report.page・report.format。

require 'set'
require_relative '../bizcore'

require_relative '../bizcore/py'

module HikariKit
  module Report
    module ReportLib
      Bz = HikariKit::Bizcore
      Sc = HikariKit::Bizcore::Scaled

      KEY_MAX = 8
      PER_PAGE_MAX = 1000
      def self._digits(s)
        return (s.length > 0 && Bz::Py.iter(s).all? { |c| '0' <= c && c <= '9' })
      end

      # `1,2,3`（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what。
      def self._cols(s, what)
        if s == ''
          return []
        end
        out = []
        for p_ in Bz::Py.split(s, ',')
          if !ReportLib._digits(p_) || p_.length > 4 || Bz::Py.int(p_) < 1
            raise Bz.invalid(what, '列番号が不正です', error_code: ErrorCodes::BAD_COLUMN_LIST)
          end
          v = Bz::Py.int(p_)
          if out.include?(v)
            raise Bz.invalid(what, '列番号が重複しています', error_code: ErrorCodes::BAD_COLUMN_LIST)
          end
          out << v
        end
        return out
      end

      # 全部の行の列数が同じであること（列数を返す）。
      def self._rect(rows, minw = 1)
        if !Bz::Py.t(rows)
          return 0
        end
        w = rows[0].length
        for r in Bz::Py.iter(rows)
          if r.length != w
            raise Bz.invalid(nil, '行の列数がそろっていません', error_code: ErrorCodes::RAGGED_ROWS)
          end
        end
        if w < minw
          raise Bz.invalid(nil, '列がありません', error_code: ErrorCodes::NO_COLUMNS)
        end
        return w
      end

      # 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。
      def self._levels(rows, keys)
        out = []
        for r, i in Bz::Py.iter(rows).each_with_index
          lv = 0
          if i > 0
            for k, j in Bz::Py.iter(keys).each_with_index
              if r[k - 1] != rows[i - 1][k - 1]
                lv = j + 1
                break
              end
            end
          end
          out << lv
        end
        return out
      end

      BREAK_KNOWN = ['keys', 'sum', 'grand', 'labelcol', 'single', 'detail', 'g'] + (1...KEY_MAX + 1).map { |i| format('s%d', i) }.to_a
      RUN_KNOWN = ['keys', 'sum']
      PAGE_KNOWN = ['head', 'keep', 'newpage']
      BLANK_KNOWN = ['cols', 'mode', 'starts']
      # キーが変わる所（report.break.*）。
      class Break
        def self.insert_totals(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, BREAK_KNOWN)
          keys = ReportLib._cols(sp.fetch('keys', ''), 'keys')
          sums = ReportLib._cols(sp.fetch('sum', ''), 'sum')
          grand = Bz.spec_int(sp, 'grand', 0, 1, 1)
          single = Bz.spec_int(sp, 'single', 0, 1, 1)
          detail = Bz.spec_int(sp, 'detail', 0, 1, 1)
          lc = sp['labelcol']
          labelcol = nil
          if !lc.nil?
            lcs = ReportLib._cols(lc, 'labelcol')
            if lcs.length != 1
              raise Bz.invalid('labelcol', 'labelcol は列 1 つです', error_code: ErrorCodes::BAD_LABEL_COLUMN)
            end
            labelcol = lcs[0]
          end
          if keys.length > KEY_MAX
            raise Bz.invalid('keys', 'キーは 8 つまでです', error_code: ErrorCodes::TOO_MANY_KEYS)
          end
          if !(Set.new(keys) & Set.new(sums)).empty?
            raise Bz.invalid('sum', 'キーの列は合計できません', error_code: ErrorCodes::SUM_KEY_OVERLAP)
          end
          if !labelcol.nil? && (keys.include?(labelcol) || sums.include?(labelcol))
            raise Bz.invalid('labelcol', '見出しの列がキー・合計の列と重なっています', error_code: ErrorCodes::BAD_LABEL_COLUMN)
          end
          n_keys = keys.length
          labels = {}
          for j in (1...n_keys + 1)
            labels[j] = sp.fetch(format('s%d', j), '小計')
          end
          glabel = sp.fetch('g', '合計')
          for name in sp.keys
            if name.start_with?('s') && ReportLib._digits(Bz::Py.slice(name, 1, nil)) && Bz::Py.int(Bz::Py.slice(name, 1, nil)) > n_keys
              raise Bz.invalid(name, 'キーの数より大きい段の見出しです', error_code: ErrorCodes::BAD_LEVEL_LABEL)
            end
          end
          w = ReportLib._rect(rows)
          for c in (keys + sums + (Bz::Py.t(labelcol) ? [labelcol] : []))
            if c > w
              raise Bz.invalid(nil, '列番号が列数を超えています', error_code: ErrorCodes::COLUMN_OUT_OF_TABLE)
            end
          end
          if rows.empty?
            return []
          end
          # 合計する列ごとの桁数
          sc = {}
          xs = {}
          for c in sums
            ps = rows.map { |r| Sc.parse_dec(r[c - 1]) }
            s_u = ps.map { |_, s| s }.max
            sc[c] = s_u
            xs[c] = ps.map { |m, s| Sc.rescale(m, s, s_u) }
          end
          lv = ReportLib._levels(rows, keys)
          n = rows.length
          out = []
          # 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい（出力する小計・合計だけ答えとして確かめる）
          acc = (0...n_keys + 1).map { |_| sums.map { |c| [c, 0] }.to_h }
          cnt = [0] * (n_keys + 1)
          total_row = lambda do |level, i_last; c, j, row|
            row = [''] * w
            for j in (0...level)
              row[keys[j] - 1] = rows[i_last][keys[j] - 1]
            end
            for c in sums
              row[c - 1] = Sc.fmt_ans(acc[level][c], sc[c])
            end
            if !labelcol.nil?
              row[labelcol - 1] = (level >= 1) ? labels[level] : glabel
            end
            return [(level >= 1) ? format('S%d', level) : 'G'] + row
          end
          close = lambda do |level_from, i_last; lev|
            # level_from 段から K 段までの小計を（深い段から）出して、積み上げを空にする
            for lev in n_keys.step(level_from - 1 + 1, -1)
              if cnt[lev] >= 2 || single == 1
                out << total_row.call(lev, i_last)
              end
              acc[lev] = sums.map { |c| [c, 0] }.to_h
              cnt[lev] = 0
            end
            nil
          end
          for i in (0...n)
            if i > 0 && lv[i] > 0
              close.call(lv[i], i - 1)
            end
            if detail == 1
              out << ['D'] + Bz::Py.iter(rows[i]).to_a.dup
            end
            for lev in (0...n_keys + 1)
              for c in sums
                acc[lev][c] += xs[c][i]
              end
              cnt[lev] += 1
            end
          end
          close.call(1, n - 1)
          if grand == 1
            out << total_row.call(0, n - 1)
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BREAK_INSERT_TOTALS, [table, spec])
          raise
        end

        def self.break_levels(table, keys)
          rows = Sc.need_rows(table)
          ks = ReportLib._cols(keys, 'keys')
          if ks.length > KEY_MAX
            raise Bz.invalid('keys', 'キーは 8 つまでです', error_code: ErrorCodes::TOO_MANY_KEYS)
          end
          w = ReportLib._rect(rows)
          if ks.any? { |k| k > w }
            raise Bz.invalid(nil, '列番号が列数を超えています', error_code: ErrorCodes::COLUMN_OUT_OF_TABLE)
          end
          return ReportLib._levels(rows, ks)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BREAK_BREAK_LEVELS, [table, keys])
          raise
        end

        def self.running_total(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, RUN_KNOWN)
          keys = ReportLib._cols(sp.fetch('keys', ''), 'keys')
          sc = ReportLib._cols(sp.fetch('sum', ''), 'sum')
          if sc.length != 1
            raise Bz.invalid('sum', 'sum は列 1 つです', error_code: ErrorCodes::BAD_SUM_COUNT)
          end
          if keys.length > KEY_MAX
            raise Bz.invalid('keys', 'キーは 8 つまでです', error_code: ErrorCodes::TOO_MANY_KEYS)
          end
          w = ReportLib._rect(rows)
          if (keys + sc).any? { |k| k > w }
            raise Bz.invalid(nil, '列番号が列数を超えています', error_code: ErrorCodes::COLUMN_OUT_OF_TABLE)
          end
          ps = rows.map { |r| Sc.parse_dec(r[sc[0] - 1]) }
          if rows.empty?  # nocov: 空の表は上の列数の検査（列番号 > 0）で弾かれる
            return []  # nocov: 同上
          end
          s_u = ps.map { |_, s| s }.max
          xs = ps.map { |m, s| Sc.rescale(m, s, s_u) }
          lv = ReportLib._levels(rows, keys)
          out = []
          t = 0
          for x, i in xs.each_with_index
            if lv[i] > 0
              t = 0
            end
            t += x
            out << Sc.fmt_ans(t, s_u)
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_BREAK_RUNNING_TOTAL, [table, spec])
          raise
        end
      end

      def self._kinds(ks)
        for k in Bz::Py.iter(ks)
          if !((k == 'D' || (k == 'G' || ((k.length == 2 && (k[0] == 'S' && '1' <= k[1] && k[1] <= '8'))))))
            raise Bz.invalid(nil, '行の種類が不正です', error_code: ErrorCodes::BAD_ROW_KIND)
          end
        end
        return ks
      end

      def self._page_starts(kinds, per_page, sp)
        head = Bz.spec_int(sp, 'head', 0, PER_PAGE_MAX, 0)
        keep = Bz.spec_int(sp, 'keep', 0, 1, 1)
        newpage = Bz.spec_int(sp, 'newpage', 0, KEY_MAX, 0)
        cap = per_page - head
        if cap < 1
          raise Bz.invalid('head', '見出しの行数が 1 ページの行数以上です', error_code: ErrorCodes::HEAD_TOO_LARGE)
        end
        n = kinds.length
        starts = []
        if n == 0
          return starts
        end
        page_start = 0  # 0 始まりの行番号
        starts << 0
        forced = false
        for i in (0...n)
          if i > page_start
            cnt = i - page_start
            newp = false
            if forced
              newp = true
              j = i
            elsif cnt >= cap
              newp = true
              j = i
              if keep == 1 && kinds[i] != 'D'
                t = i
                while t > page_start + 1 && kinds[t] != 'D'
                  t -= 1
                end
                if kinds[t] == 'D'
                  j = t
                end
              end
            end
            if newp
              starts << j
              page_start = j
            end
          end
          k = kinds[i]
          forced = (newpage > 0 && (k[0] == 'S' && Bz::Py.int(k[1]) <= newpage))
        end
        return starts
      end

      def self._per_page(v)
        if v < 1
          raise Bz.invalid(nil, '1 ページの行数は 1 以上です', error_code: ErrorCodes::PER_PAGE_TOO_SMALL)
        end
        if v > PER_PAGE_MAX
          raise Bz.range_error('1 ページの行数は 1000 までです', error_code: ErrorCodes::PER_PAGE_TOO_LARGE)
        end
        return v
      end

      # 改ページ（report.page.*）。
      class Page
        def self.breaks(kinds, per_page, spec)
          ks = ReportLib._kinds(Sc.need_list(kinds))
          pp = ReportLib._per_page(per_page)
          sp = Bz.parse_spec(spec, PAGE_KNOWN)
          return ReportLib._page_starts(ks, pp, sp).map { |s| s + 1 }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAGE_BREAKS, [kinds, per_page, spec])
          raise
        end

        def self.numbers(kinds, per_page, spec)
          ks = ReportLib._kinds(Sc.need_list(kinds))
          pp = ReportLib._per_page(per_page)
          sp = Bz.parse_spec(spec, PAGE_KNOWN)
          starts = ReportLib._page_starts(ks, pp, sp)
          out = []
          pg = 0
          nxt = 0
          for i in (0...ks.length)
            while nxt < starts.length && starts[nxt] <= i
              pg += 1
              nxt += 1
            end
            out << pg
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAGE_NUMBERS, [kinds, per_page, spec])
          raise
        end

        def self.carry(amounts, pages)
          items = Sc.need_list(amounts)
          ps = Sc.need_list(pages)
          if items.length != ps.length
            raise Bz.invalid(nil, '件数が違います', error_code: ErrorCodes::COUNT_MISMATCH)
          end
          if ps.empty?
            return []
          end
          if ps[0] != 1 || Bz::Py.zip(ps, Bz::Py.slice(ps, 1, nil)).any? { |a, b| ![0, 1].include?(b - a) }
            raise Bz.invalid(nil, 'ページ番号は 1 から 0 か 1 ずつ増えます', error_code: ErrorCodes::BAD_PAGE_NUMBERS)
          end
          parsed = items.map { |a| (a != '') ? Sc.parse_dec(a) : nil }
          s_u = (parsed.select { |pr| Bz::Py.t(pr) }.flat_map { |pr| [pr[1]].map { |s| s } }.max || 0)
          xs = parsed.map { |pr| Bz::Py.t(pr) ? Sc.rescale(pr[0], pr[1], s_u) : 0 }
          npage = ps[-1]
          tot = [0] * (npage + 1)
          for p_, x in Bz::Py.zip(ps, xs)
            tot[p_] += x
          end
          out = []
          cin = 0
          for p_ in (1...npage + 1)
            cout = cin + tot[p_]
            out << [p_.to_s, Sc.fmt_ans(cin, s_u), Sc.fmt_ans(tot[p_], s_u), Sc.fmt_ans(cout, s_u)]
            cin = cout
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_PAGE_CARRY, [amounts, pages])
          raise
        end
      end

      def self._cp_width(ch)
        o = ch.ord
        if o < 32 || o == 127
          raise Bz.invalid(nil, '制御文字は幅を決められません', error_code: ErrorCodes::CONTROL_CHAR)
        end
        if 32 <= o && o <= 126 || 65377 <= o && o <= 65439
          return 1
        end
        return 2
      end

      def self._width(s)
        return Bz::Py.iter(s).map { |c| ReportLib._cp_width(c) }.sum
      end

      FW_DIGIT = '０１２３４５６７８９'
      def self._need_range(v, lo, hi, error_code = ComErrorCodes::BAD_ENUM)
        if v < lo || v > hi
          raise Bz.invalid(nil, '範囲の外です', error_code: error_code)
        end
        return v
      end

      # 表示の整え（report.format.*）。
      class Format
        def self.blank_repeats(table, spec)
          rows = Sc.need_rows(table)
          sp = Bz.parse_spec(spec, BLANK_KNOWN)
          cols = ReportLib._cols(sp.fetch('cols', ''), 'cols')
          mode = Bz.spec_int(sp, 'mode', 0, 1, 0)
          st = ReportLib._cols(sp.fetch('starts', ''), 'starts')
          w = ReportLib._rect(rows)
          if cols.any? { |c| c > w }
            raise Bz.invalid(nil, '列番号が列数を超えています', error_code: ErrorCodes::COLUMN_OUT_OF_TABLE)
          end
          starts = Set.new(st)
          out = []
          for r, i in rows.each_with_index
            row = Bz::Py.iter(r).to_a.dup
            if i > 0 && !starts.include?(i + 1)
              prev = rows[i - 1]
              same = true
              for c in cols
                eq = r[c - 1] == prev[c - 1]
                if mode == 0
                  same = (Bz::Py.t(same) ? eq : same)
                  if Bz::Py.t(same)
                    row[c - 1] = ''
                  end
                elsif eq
                  row[c - 1] = ''
                end
              end
            end
            out << row
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_BLANK_REPEATS, [table, spec])
          raise
        end

        def self.display_width(text)
          return ReportLib._width(text)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_DISPLAY_WIDTH, [text])
          raise
        end

        def self.fit(text, width, align, overflow)
          look_text = text
          w = ReportLib._need_range(width, 0, 1000, ErrorCodes::BAD_WIDTH)
          al = ReportLib._need_range(align, 0, 2)
          ov = ReportLib._need_range(overflow, 0, 1)
          tw = ReportLib._width(text)
          if tw > w
            if ov == 0
              raise Bz.range_error('幅に入りません', error_code: ErrorCodes::TEXT_TOO_WIDE)
            end
            cut, acc = [], 0
            for ch in text.chars
              cw = ReportLib._cp_width(ch)
              if acc + cw > w
                break
              end
              cut << ch
              acc += cw
            end
            text, tw = cut.join(''), acc
          end
          extra = w - tw
          if al == 0
            return text + ' ' * extra
          end
          if al == 1
            return ' ' * extra + text
          end
          left = extra / 2
          return ' ' * left + text + ' ' * (extra - left)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_FIT, [look_text, width, align, overflow])
          raise
        end

        def self.amount(value, width, neg_style, comma, fullwidth)
          m, sc = Sc.parse_dec(value)
          w = ReportLib._need_range(width, 0, 1000, ErrorCodes::BAD_WIDTH)
          ns = ReportLib._need_range(neg_style, 0, 4)
          neg = m < 0
          body = Sc.fmt_dec(m.abs, sc)
          ip, _, fp = body.partition('.')
          if Bz::Py.t(comma)
            g = []
            while ip.length > 3
              g << Bz::Py.slice(ip, -3, nil)
              ip = Bz::Py.slice(ip, nil, -3)
            end
            g << ip
            ip = g.reverse.join(',')
          end
          s = ip + (Bz::Py.t(fp) ? '.' + fp : '')
          if Bz::Py.t(fullwidth)
            res = []
            for ch in s.chars
              if ch == ','
                res << '，'
              elsif ch == '.'
                res << '．'
              else
                res << FW_DIGIT[Bz::Py.int(ch)]
              end
            end
            s = res.join('')
          end
          if neg
            if ns == 0
              s = (Bz::Py.t(fullwidth) ? '－' : '-') + s
            elsif ns == 1
              s = '▲' + s
            elsif ns == 2
              s = '△' + s
            elsif ns == 3
              s = Bz::Py.t(fullwidth) ? '（' + s + '）' : '(' + s + ')'
            else
              s = s + (Bz::Py.t(fullwidth) ? '－' : '-')
            end
          end
          tw = ReportLib._width(s)
          if tw > w && w > 0
            raise Bz.range_error('幅に入りません', error_code: ErrorCodes::TEXT_TOO_WIDE)
          end
          pad = (!Bz::Py.t(fullwidth)) ? ' ' : '　'
          if w > 0
            k = (w - tw) / (Bz::Py.t(fullwidth) ? 2 : 1)
            s = pad * k + s
            if (w - tw) % (Bz::Py.t(fullwidth) ? 2 : 1) != 0
              s = ' ' + s
            end
          end
          return s
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_FORMAT_AMOUNT, [value, width, neg_style, comma, fullwidth])
          raise
        end
      end
    end
  end
end
