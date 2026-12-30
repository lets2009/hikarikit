# frozen_string_literal: true

module HikariKit
  module Validate
    # 表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id validate.table.*）。仕様は 説明書_入力の検査モジュール.md
    module TableCheck
      RC = RuleCheck
      REASONS = RC::REASONS
      ROW_KINDS = %w[le lt eq ne sumeq prodeq reqif reqany].freeze

      module_function

      def opts_check(options)
        o = K.parse_opts(options, %w[header trim nulls all max_errors])
        [K.opt_int(o, 'header', 0, 1, 0), K.opt_int(o, 'trim', 0, 1, 0), K.opt_int(o, 'nulls', 0, 1, 0),
         K.opt_int(o, 'all', 0, 1, 0), K.opt_int(o, 'max_errors', 1, 10_000_000, 1_000_000)]
      end

      def key_cols(cols)
        raise B.invalid(error_code: ErrorCodes::BAD_KEY_COLUMNS) if cols.empty? || cols.length > 20

        out = []
        cols.each do |c|
          raise B.invalid(error_code: ErrorCodes::BAD_KEY_COLUMNS) if !K.isdig(c) || c.length > 4 || c[0] == '0' || c.to_i > K::MAX_COLS || out.include?(c.to_i)

          out << c.to_i
        end
        out
      end

      def row_col(x, w)
        raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if !K.isdig(x) || x.length > 4 || x[0] == '0' || x.to_i > K::MAX_COLS

        x.to_i
      end

      def prep_row_rules(rr)
        raise B.range_error(error_code: ErrorCodes::TOO_MANY_RULES) if rr.length > 10_000

        out = []
        rr.each_with_index do |r, idx|
          w = "rules:#{idx + 1}"
          raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.empty? || !ROW_KINDS.include?(r[0])

          k = r[0]
          if %w[le lt eq ne].include?(k)
            raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if ![3, 4].include?(r.length) || (r.length == 4 && !%w[n d s].include?(r[3]))

            out << [k, [row_col(r[1], w), row_col(r[2], w)], r.length == 4 ? r[3] : 'n']
          elsif k == 'sumeq'
            raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.length < 3

            out << [k, r[1..].map { |x| row_col(x, w) }, nil]
          elsif k == 'prodeq'
            raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.length != 4

            out << [k, r[1..].map { |x| row_col(x, w) }, nil]
          elsif k == 'reqif'
            raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.length != 4

            out << [k, [row_col(r[1], w), row_col(r[3], w)], r[2]]
          else
            raise B.invalid(w, error_code: ErrorCodes::BAD_RULE_ROW) if r.length < 3

            out << [k, r[1..].map { |x| row_col(x, w) }, nil]
          end
        end
        out
      end

      # 比べるための値にする。n 数・d 日付・s 文字列。読めなければ nil
      def read_cmp(v, t)
        if t == 'n'
          begin
            return K.read_number(v, 0)
          rescue *CATCH
            return nil
          end
        end
        return RC.date_iso(v) if t == 'd'

        v
      end

      def cmp(a, b, t)
        t == 'n' ? K.dec_cmp(a, b) : (a <=> b)
      end

      # 表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す
      def check(table, rules, options)
        header, trim, nulls, allf, maxe = opts_check(options)
        cols = RC.prep_rules(rules)
        K.check_table(table)
        out = []
        table.each_with_index do |row, idx|
          ri = idx + 1
          next if header.positive? && ri == 1

          cols.keys.sort.each do |col|
            raw = K.cell(row, col)
            v = trim.positive? ? K.strip(raw) : raw
            blank = nulls.positive? ? K.blank?(v) : K.strip(v).empty?
            cols[col].each do |kind, p|
              code = RC::RULES[kind][1]
              if kind == 'required'
                bad = blank
              elsif blank
                next
              else
                begin
                  bad = !RC.run_rule(kind, v, p)
                rescue *CATCH
                  bad = true  # nocov: 各規則の関数が読み取りの失敗を自分で偽にするので、ここまで例外は来ない
                end
              end
              next unless bad

              out << [ri.to_s, col.to_s, code.to_s, REASONS[code], raw]
              return out if out.length >= maxe
              break if allf.zero?
              break if kind == 'required'
            end
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_CHECK, [table, rules, options])
        raise
      end

      # 誤りの一覧を理由ごとに数える
      def summary(errors)
        errors.each { |r| raise B.shape_error(error_code: ErrorCodes::BAD_ERROR_LIST) if r.length != 5 }
        cnt = {}
        errors.each do |r|
          raise B.invalid(error_code: ErrorCodes::BAD_ERROR_LIST) unless K.isdig(r[2])

          cnt[r[2].to_i] = (cnt[r[2].to_i] || 0) + 1
        end
        cnt.keys.sort.map { |k| [k.to_s, REASONS.fetch(k, ''), cnt[k].to_s] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_SUMMARY, [errors])
        raise
      end

      # キーの重複を見つける
      def find_duplicates(table, keys, options)
        o = K.parse_opts(options, %w[header fold skip_blank])
        header = K.opt_int(o, 'header', 0, 1, 0)
        fold = K.opt_int(o, 'fold', 0, 7, 0)
        skip = K.opt_int(o, 'skip_blank', 0, 1, 0)
        kc = key_cols(keys)
        seen = {}
        out = []
        K.data_rows(table, header.positive?).each do |ri, row|
          cs = kc.map { |c| K.cell(row, c) }
          next if skip.positive? && cs.all? { |x| K.strip(x).empty? }

          k = cs.map { |x| K.fold_key(x, fold) }
          if seen.key?(k)
            out << [ri.to_s, seen[k].to_s] + cs
          else
            seen[k] = ri
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_FIND_DUPLICATES, [table, keys, options])
        raise
      end

      # コードが別の表にあるか調べる（参照の検査）
      def check_ref(table, cols, ref, refcols, options)
        o = K.parse_opts(options, %w[header ref_header fold skip_blank])
        header = K.opt_int(o, 'header', 0, 1, 0)
        rheader = K.opt_int(o, 'ref_header', 0, 1, 0)
        fold = K.opt_int(o, 'fold', 0, 7, 0)
        skip = K.opt_int(o, 'skip_blank', 0, 1, 1)
        kc = key_cols(cols)
        rc = key_cols(refcols)
        raise B.invalid(error_code: ErrorCodes::KEY_COLUMN_COUNT_MISMATCH) if kc.length != rc.length

        keys = {}
        K.data_rows(ref, rheader.positive?).each { |_, r| keys[rc.map { |c| K.fold_key(K.cell(r, c), fold) }] = true }
        out = []
        K.data_rows(table, header.positive?).each do |ri, row|
          cs = kc.map { |c| K.cell(row, c) }
          next if skip.positive? && cs.all? { |x| K.strip(x).empty? }

          out << [ri.to_s, kc.map(&:to_s).join('+'), '191', REASONS[191], cs.join(',')] unless keys.key?(cs.map { |x| K.fold_key(x, fold) })
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_CHECK_REF, [table, cols, ref, refcols, options])
        raise
      end

      # 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）
      def check_rows(table, rr, options)
        o = K.parse_opts(options, %w[header trim])
        header = K.opt_int(o, 'header', 0, 1, 0)
        trim = K.opt_int(o, 'trim', 0, 1, 0)
        rules = prep_row_rules(rr)
        out = []
        K.data_rows(table, header.positive?).each do |ri, row|
          g = lambda do |c|
            v = K.cell(row, c)
            trim.positive? ? K.strip(v) : v
          end
          rules.each do |k, cols, extra|
            vals = cols.map { |c| g.call(c) }
            err = lambda do |code|
              out << [ri.to_s, cols.map(&:to_s).join('+'), code.to_s, REASONS[code], vals.join(',')]
            end
            if %w[le lt eq ne].include?(k)
              a, b = vals
              next if K.strip(a).empty? || K.strip(b).empty?

              x = read_cmp(a, extra)
              y = read_cmp(b, extra)
              if x.nil? || y.nil?
                err.call(185)
                next
              end
              c = cmp(x, y, extra)
              bad = { 'le' => c.positive?, 'lt' => c >= 0, 'eq' => c != 0, 'ne' => c.zero? }[k]
              err.call({ 'le' => 181, 'lt' => 182, 'eq' => 183, 'ne' => 184 }[k]) if bad
            elsif k == 'sumeq'
              next if K.strip(vals[0]).empty?

              begin
                tot = K.read_number(vals[0], 0)
                parts = vals[1..].reject { |v| K.strip(v).empty? }.map { |v| K.read_number(v, 0) }
              rescue *CATCH
                err.call(185)
                next
              end
              s, sc = K.sum_scaled(parts + [[0, 0]], false)
              err.call(186) if K.dec_cmp(tot, [s, sc]) != 0
            elsif k == 'prodeq'
              next if vals.any? { |v| K.strip(v).empty? }

              begin
                tot, a, b = vals.map { |v| K.read_number(v, 0) }
              rescue *CATCH
                err.call(185)
                next
              end
              err.call(187) if K.dec_cmp(tot, [a[0] * b[0], a[1] + b[1]]) != 0
            elsif k == 'reqif'
              err.call(188) if vals[0] == extra && K.strip(vals[1]).empty?
            elsif vals.all? { |v| K.strip(v).empty? }
              err.call(189)
            end
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_CHECK_ROWS, [table, rr, options])
        raise
      end

      # 合計が明細の和と合うか調べる
      def check_sum(detail, totals, spec)
        o = K.parse_opts(spec, %w[key value tkey tvalue header total_header trim], %w[key value tkey tvalue])
        cs = %w[key value tkey tvalue].map do |name|
          v = o[name]
          raise B.invalid(name, error_code: ErrorCodes::BAD_SUM_COLUMN) if !K.isdig(v) || v.length > 4 || v[0] == '0' || v.to_i > K::MAX_COLS

          v.to_i
        end
        kcol, vcol, tkcol, tvcol = cs
        h = K.opt_int(o, 'header', 0, 1, 0)
        th = K.opt_int(o, 'total_header', 0, 1, 0)
        trim = K.opt_int(o, 'trim', 0, 1, 0)
        key = lambda do |r, c|
          v = K.cell(r, c)
          trim.positive? ? K.strip(v) : v
        end
        sums = {}
        bad_rows = []
        K.data_rows(detail, h.positive?).each do |ri, r|
          k = key.call(r, kcol)
          v = K.cell(r, vcol)
          if K.strip(v).empty?
            sums[k] ||= []
            next
          end
          begin
            (sums[k] ||= []) << K.read_number(v, 0)
          rescue *CATCH
            sums[k] ||= []
            bad_rows << ri
          end
        end
        out203 = bad_rows.map { |ri| [ri.to_s, vcol.to_s, '203', REASONS[203], K.cell(detail[ri - 1], vcol)] }
        tkeys = {}
        e201 = []
        t203 = []
        K.data_rows(totals, th.positive?).each do |ri, r|
          k = key.call(r, tkcol)
          tkeys[k] = true
          tv = K.cell(r, tvcol)
          next if K.strip(tv).empty?

          begin
            t = K.read_number(tv, 0)
          rescue *CATCH
            t203 << [ri.to_s, tvcol.to_s, '203', REASONS[203], tv]
            next
          end
          s, sc = K.sum_scaled((sums[k] || []) + [[0, 0]], false)
          e201 << [ri.to_s, tvcol.to_s, '201', REASONS[201], "#{tv}/#{K.fmt_dec(s, sc)}"] if K.dec_cmp(t, [s, sc]) != 0
        end
        e202 = K.data_rows(detail, h.positive?).reject { |_, r| tkeys.key?(key.call(r, kcol)) }
                .map { |ri, r| [ri.to_s, kcol.to_s, '202', REASONS[202], K.cell(r, kcol)] }
        e201 + e202 + out203 + t203
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TABLE_CHECK_SUM, [detail, totals, spec])
        raise
      end
    end
  end
end
