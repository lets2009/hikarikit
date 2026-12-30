# frozen_string_literal: true

module HikariKit
  module Delta
    # 前後の 2 つの表をキーで突き合わせた差分（追加・削除・変更した列・件数）の抽出（関数 id delta.diff.*）。仕様は 説明書_データ移行モジュール.md
    module Diff
      B = HikariKit::Bizcore
      K = HikariKit::Migrate::Core
      CATCH = K::CATCH

      module_function

      def delta_spec(spec)
        o = K.parse_opts(spec, %w[key cols header dupkey trim num], ['key'])
        key = K.parse_cols(o['key'], 'key', 20)
        cols = K.opt_cols(o, 'cols', K::MAX_COLS)
        raise B.invalid('cols', error_code: ErrorCodes::COLS_OVERLAP_KEY) if !cols.nil? && cols.any? { |c| key.include?(c) }

        num = K.opt_cols(o, 'num', K::MAX_COLS) || []
        [key, cols, K.opt_int(o, 'header', 0, 1, 0), K.opt_int(o, 'dupkey', 0, 2, 0), K.opt_int(o, 'trim', 0, 1, 0), num]
      end

      # キーの順に並べた [[キーの組, 行]]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行
      def load_keyed(table, key, header, dupkey, trim, label)
        K.check_table(table)
        items = []
        table.each_with_index do |r, idx|
          i = idx + 1
          next if header.positive? && i == 1

          k = key.map { |c| trim.positive? ? K.strip(K.cell(r, c)) : K.cell(r, c) }
          items << [k, i, r]
        end
        items.sort_by! { |k, i, _| [k, i] }
        out = []
        dups = []
        items.each do |k, i, r|
          if !out.empty? && out[-1][0] == k
            dups << i
            out[-1] = [k, r] if dupkey == 2
            next
          end
          out << [k, r]
        end
        raise B.invalid("#{label}:#{dups.min}", error_code: ErrorCodes::DUPLICATE_KEY) if !dups.empty? && dupkey.zero?

        out
      end

      def cells_equal?(a, b, trim, numeric)
        if trim.positive?
          a = K.strip(a)
          b = K.strip(b)
        end
        if numeric
          return true if a.empty? && b.empty?

          begin
            x = K.read_number(a, 0)
            y = K.read_number(b, 0)
            return K.dec_cmp(x, y).zero?
          rescue *CATCH
            return a == b
          end
        end
        a == b
      end

      def delta(before, after, spec)
        key, cols, header, dupkey, trim, num = delta_spec(spec)
        a_rows = load_keyed(before, key, header, dupkey, trim, 'before')
        b_rows = load_keyed(after, key, header, dupkey, trim, 'after')
        w = [K.width(before), K.width(after)].max
        cmp_cols = cols.nil? ? (1..w).reject { |c| key.include?(c) } : cols
        events = []
        i = 0
        j = 0
        while i < a_rows.length || j < b_rows.length
          if j >= b_rows.length || (i < a_rows.length && (a_rows[i][0] <=> b_rows[j][0]).negative?)
            events << ['D', a_rows[i][0], a_rows[i][1], nil, []]
            i += 1
          elsif i >= a_rows.length || (b_rows[j][0] <=> a_rows[i][0]).negative?
            events << ['A', b_rows[j][0], nil, b_rows[j][1], []]
            j += 1
          else
            ra = a_rows[i][1]
            rb = b_rows[j][1]
            ch = cmp_cols.reject { |c| cells_equal?(K.cell(ra, c), K.cell(rb, c), trim, num.include?(c)) }
            events << [ch.empty? ? 'U' : 'C', a_rows[i][0], ra, rb, ch]
            i += 1
            j += 1
          end
        end
        [events, key]
      end

      # 前後の表の差分（追加・変更の列・削除）
      def diff(before, after, spec)
        events, key = delta(before, after, spec)
        out = []
        events.each do |kind, _k, ra, rb, ch|
          keycells = key.map { |c| K.cell(rb.nil? ? ra : rb, c) }
          if %w[A D].include?(kind)
            out << [kind, '0', '', ''] + keycells
          elsif kind == 'C'
            ch.each { |c| out << ['C', c.to_s, K.cell(ra, c), K.cell(rb, c)] + keycells }
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_DIFF, [before, after, spec])
        raise
      end

      def added(before, after, spec)
        delta(before, after, spec)[0].select { |e| e[0] == 'A' }.map { |e| e[3].dup }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_ADDED, [before, after, spec])
        raise
      end

      def deleted(before, after, spec)
        delta(before, after, spec)[0].select { |e| e[0] == 'D' }.map { |e| e[2].dup }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_DELETED, [before, after, spec])
        raise
      end

      def changed_rows(before, after, spec)
        delta(before, after, spec)[0].select { |e| e[0] == 'C' }.map { |e| e[3].dup }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_CHANGED_ROWS, [before, after, spec])
        raise
      end

      # 追加・変更・削除・変更なしの件数
      def summary(before, after, spec)
        n = { 'A' => 0, 'C' => 0, 'D' => 0, 'U' => 0 }
        delta(before, after, spec)[0].each { |e| n[e[0]] += 1 }
        [n['A'], n['C'], n['D'], n['U']]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_SUMMARY, [before, after, spec])
        raise
      end

      # 列ごとの変更の件数
      def changed_columns(before, after, spec)
        cnt = {}
        delta(before, after, spec)[0].each { |e| e[4].each { |c| cnt[c] = (cnt[c] || 0) + 1 } }
        cnt.keys.sort.map { |c| [c.to_s, cnt[c].to_s] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_CHANGED_COLUMNS, [before, after, spec])
        raise
      end

      # 前後で差分が無いか
      def is_same(before, after, spec)
        delta(before, after, spec)[0].all? { |e| e[0] == 'U' }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_DIFF_IS_SAME, [before, after, spec])
        raise
      end
    end
  end
end
