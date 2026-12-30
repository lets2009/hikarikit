# frozen_string_literal: true

module HikariKit
  module ReconcileTotals
    # 移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ（仕様は 説明書_データ移行モジュール.md）
    module Totals
      B = HikariKit::Bizcore
      K = HikariKit::Migrate::Core
      CATCH = K::CATCH
      CT_KINDS = %w[sum hash ordhash nonblank blank distinct].freeze

      module_function

      def sha256(bytes)
        Digest::SHA256.digest(bytes)
      end

      def enc(c)
        b = c.b
        "#{b.bytesize}:".b + b
      end

      # 列のセル 1 つのダイジェスト（32 バイト）
      def cell_digest(c)
        sha256('C'.b + enc(c))
      end

      def row_digest(cells)
        sha256('R'.b + "#{cells.length};".b + cells.map { |c| enc(c) }.join)
      end

      # 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする
      def set_hash(digests)
        t = 0
        digests.each { |d| t = (t + d.byteslice(0, 16).unpack1('H*').to_i(16)) & ((1 << 128) - 1) }
        format('%032x', t)
      end

      # 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする
      def ordered_hash(digests)
        h = Digest::SHA256.new
        digests.each { |d| h.update(d) }
        h.digest.byteslice(0, 16).unpack1('H*')
      end

      def flag(x)
        x == true || (x.is_a?(Integer) && x != 0)
      end

      def norm_cell(c, trim, num)
        c = K.strip(c) if flag(trim)
        if flag(num)
          return '' if K.strip(c).empty?

          v, s = K.read_number(c, 2)
          return K.fmt_dec(v, s)
        end
        c
      end

      def colnorm(rows, col, trim, num)
        rows.map do |i, r|
          begin
            norm_cell(K.cell(r, col), trim, num)
          rescue *CATCH => e
            raise K.at(e, i.to_s)
          end
        end
      end

      def col_opts(options)
        o = K.parse_opts(options, %w[header trim num])
        [K.opt_int(o, 'header', 0, 1, 0), K.opt_int(o, 'trim', 0, 1, 0), K.opt_int(o, 'num', 0, 1, 0)]
      end

      def row_opts(options, allowed = %w[header trim num cols])
        o = K.parse_opts(options, allowed)
        [K.opt_int(o, 'header', 0, 1, 0), K.opt_int(o, 'trim', 0, 1, 0), K.opt_cols(o, 'num', K::MAX_COLS) || [],
         K.opt_cols(o, 'cols', K::MAX_COLS)]
      end

      # 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か
      def row_cells(row, cols, ncols_all, trim, num, ri)
        cs = cols.nil? ? (1..ncols_all).to_a : cols
        out = []
        cs.each_with_index do |c, idx|
          begin
            out << norm_cell(K.cell(row, c), trim, num.include?(idx + 1))
          rescue *CATCH => e
            raise K.at(e, "#{ri}:#{c}")
          end
        end
        out
      end

      def digests_of(table, h, t, num, cols)
        rows = K.data_rows(table, h.positive?)
        w = K.width(table)
        rows.map { |i, r| row_digest(row_cells(r, cols, w, t, num, i)) }
      end

      def read_col_nums(rows, col, blank_mode)
        vals = []
        rows.each do |i, r|
          c = K.cell(r, col)
          if K.strip(c).empty?
            raise B.invalid(i.to_s, error_code: ErrorCodes::BLANK_NUMBER) if blank_mode == 1

            next
          end
          begin
            vals << K.read_number(c, 0)
          rescue *CATCH => e
            raise K.at(e, i.to_s)
          end
        end
        vals
      end

      def parse_ct_spec(spec)
        o = K.parse_opts(spec, %w[cols table])
        items = []
        if o.key?('cols')
          parts = B.split_all(o['cols'], ',')
          raise B.invalid('cols', error_code: ErrorCodes::BAD_CONTROL_SPEC) if parts.length > K::MAX_COLS

          parts.each do |p|
            c, _, k = p.partition(':')
            raise B.invalid('cols', error_code: ErrorCodes::BAD_CONTROL_SPEC) if !K.isdig(c) || c.length > 4 || c[0] == '0' || c.to_i > K::MAX_COLS || !CT_KINDS.include?(k)

            items << [c.to_i, k]
          end
        end
        tk = o['table']
        raise B.invalid('table', error_code: ErrorCodes::BAD_CONTROL_SPEC) if !tk.nil? && !%w[hash ordhash].include?(tk)

        [items, tk]
      end

      def tot_key(r)
        [K.isdig(r[0]) ? r[0].to_i : 0, r[1]]
      end

      # SHA-256 を 16 進で出す（UTF-8）
      def sha256_hex(t)
        K.surrogate_free(t)
        sha256(t.b).unpack1('H*')
      end

      # 列のハッシュ（行の順によらない）
      def column_hash(table, col, options)
        K.need_col(col)
        h, t, n = col_opts(options)
        vals = colnorm(K.data_rows(table, h.positive?), col, t, n)
        set_hash(vals.map { |v| cell_digest(v) })
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_COLUMN_HASH, [table, col, options])
        raise
      end

      # 列のハッシュ（行の順を含む）
      def column_hash_ordered(table, col, options)
        K.need_col(col)
        h, t, n = col_opts(options)
        vals = colnorm(K.data_rows(table, h.positive?), col, t, n)
        ordered_hash(vals.map { |v| cell_digest(v) })
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_COLUMN_HASH_ORDERED, [table, col, options])
        raise
      end

      # 1 行のハッシュ
      def row_hash(cells, options)
        o = K.parse_opts(options, %w[trim num])
        t = K.opt_int(o, 'trim', 0, 1, 0)
        num = K.opt_cols(o, 'num', K::MAX_COLS) || []
        raise B.range_error(error_code: ErrorCodes::ROW_TOO_WIDE) if cells.length > K::MAX_COLS

        row_digest(row_cells(cells, nil, cells.length, t, num, 1)).unpack1('H*')[0, 32]
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_ROW_HASH, [cells, options])
        raise
      end

      # 表のハッシュ（行の順によらない）
      def table_hash(table, options)
        h, t, num, cols = row_opts(options)
        set_hash(digests_of(table, h, t, num, cols))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_TABLE_HASH, [table, options])
        raise
      end

      # 表のハッシュ（行の順を含む）
      def table_hash_ordered(table, options)
        h, t, num, cols = row_opts(options)
        ordered_hash(digests_of(table, h, t, num, cols))
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_TABLE_HASH_ORDERED, [table, options])
        raise
      end

      # 列の合計（小数も正確に）
      def column_sum(table, col, options)
        K.need_col(col)
        o = K.parse_opts(options, %w[header blank])
        h = K.opt_int(o, 'header', 0, 1, 0)
        b = K.opt_int(o, 'blank', 0, 1, 0)
        t, s = K.sum_scaled(read_col_nums(K.data_rows(table, h.positive?), col, b))
        K.fmt_dec(t, s)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_COLUMN_SUM, [table, col, options])
        raise
      end

      # キーごとの件数と合計
      def group_totals(table, kcol, vcol, options)
        K.need_col(kcol)
        K.need_col(vcol)
        o = K.parse_opts(options, %w[header trim])
        h = K.opt_int(o, 'header', 0, 1, 0)
        tr = K.opt_int(o, 'trim', 0, 1, 0)
        rows = K.data_rows(table, h.positive?)
        groups = {}
        allv = []
        rows.each do |i, r|
          k = K.cell(r, kcol)
          k = K.strip(k) if tr.positive?
          g = (groups[k] ||= [0, []])
          g[0] += 1
          c = K.cell(r, vcol)
          next if K.strip(c).empty?

          begin
            v = K.read_number(c, 0)
          rescue *CATCH => e
            raise K.at(e, i.to_s)
          end
          g[1] << v
          allv << v
        end
        sc = allv.map { |_, s| s }.max || 0
        raise B.range_error(error_code: HikariKit::Migrate::ErrorCodes::SCALE_TOO_LARGE) if sc > K::MAX_SCALE_SUM

        out = []
        groups.keys.sort.each do |k|
          n, vs = groups[k]
          tot, = K.sum_scaled(vs + [[0, sc]])
          out << [k, n.to_s, K.fmt_dec(tot, sc)]
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_GROUP_TOTALS, [table, kcol, vcol, options])
        raise
      end

      # コントロールトータル（件数・合計・ハッシュ）を出す
      def control_totals(table, spec, options)
        items, tk = parse_ct_spec(spec)
        h, t, num, = row_opts(options, %w[header trim num])
        rows = K.data_rows(table, h.positive?)
        out = [['0', 'rows', rows.length.to_s]]
        items.each do |col, k|
          if k == 'sum'
            ts, sc = K.sum_scaled(read_col_nums(rows, col, 0))
            out << [col.to_s, k, K.fmt_dec(ts, sc)]
            next
          end
          vals = colnorm(rows, col, t, num.include?(col))
          case k
          when 'hash' then out << [col.to_s, k, set_hash(vals.map { |v| cell_digest(v) })]
          when 'ordhash' then out << [col.to_s, k, ordered_hash(vals.map { |v| cell_digest(v) })]
          when 'nonblank' then out << [col.to_s, k, vals.count { |v| !K.strip(v).empty? }.to_s]
          when 'blank' then out << [col.to_s, k, vals.count { |v| K.strip(v).empty? }.to_s]
          else out << [col.to_s, k, vals.reject { |v| K.strip(v).empty? }.uniq.length.to_s]
          end
        end
        if tk
          ds = digests_of(table, h, t, num, nil)
          out << ['0', "table#{tk}", tk == 'hash' ? set_hash(ds) : ordered_hash(ds)]
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_CONTROL_TOTALS, [table, spec, options])
        raise
      end

      # 移行の前後のコントロールトータルを突き合わせる
      def compare_totals(a, b)
        (a + b).each { |r| raise B.shape_error(error_code: ErrorCodes::BAD_TOTAL_COLUMN) if r.length != 3 }
        (a + b).each { |r| raise B.invalid(error_code: ErrorCodes::BAD_TOTAL_COLUMN) unless K.isdig(r[0]) }
        da = a.to_h { |r| [tot_key(r), r[2]] }
        db = b.to_h { |r| [tot_key(r), r[2]] }
        out = []
        (da.keys | db.keys).sort.each do |k|
          if da.key?(k) && db.key?(k)
            x = da[k]
            y = db[k]
            same = x == y
            if !same && k[1] == 'sum'
              begin
                same = K.dec_cmp(K.read_number(x), K.read_number(y)).zero?
              rescue *CATCH
                same = false
              end
            end
            out << [k[0].to_s, k[1], x, y, same ? 'OK' : 'NG']
          elsif da.key?(k)
            out << [k[0].to_s, k[1], da[k], '', '前のみ']
          else
            out << [k[0].to_s, k[1], '', db[k], '後のみ']
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_COMPARE_TOTALS, [a, b])
        raise
      end

      # 移行の前後で、相手のない行を特定する
      def unmatched_rows(before, after, options)
        o = K.parse_opts(options, %w[header trim num cols cols_b])
        h = K.opt_int(o, 'header', 0, 1, 0)
        t = K.opt_int(o, 'trim', 0, 1, 0)
        num = K.opt_cols(o, 'num', K::MAX_COLS) || []
        ca = K.opt_cols(o, 'cols', K::MAX_COLS)
        cb = K.opt_cols(o, 'cols_b', K::MAX_COLS) || ca
        digs = lambda do |table, cols|
          w = K.width(table)
          K.data_rows(table, h.positive?).map { |i, r| [i, row_digest(row_cells(r, cols, w, t, num, i)).unpack1('H*')[0, 32]] }
        end
        da = digs.call(before, ca)
        db = digs.call(after, cb)
        sa = da.sort_by { |i, hx| [hx, i] }
        sb = db.sort_by { |i, hx| [hx, i] }
        i = 0
        j = 0
        ua = []
        ub = []
        while i < sa.length && j < sb.length
          if sa[i][1] == sb[j][1]
            i += 1
            j += 1
          elsif sa[i][1] < sb[j][1]
            ua << sa[i]
            i += 1
          else
            ub << sb[j]
            j += 1
          end
        end
        ua += sa[i..]
        ub += sb[j..]
        ua.sort.map { |r, hx| ['前', r.to_s, hx] } + ub.sort.map { |r, hx| ['後', r.to_s, hx] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_UNMATCHED_ROWS, [before, after, options])
        raise
      end

      # 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）
      def block_hashes(table, size, options)
        raise B.invalid(error_code: ErrorCodes::BAD_BLOCK_SIZE) if size < 1
        raise B.range_error(error_code: ErrorCodes::BLOCK_SIZE_TOO_LARGE) if size > K::MAX_LEN * 10

        h, t, num, cols = row_opts(options)
        rows = K.data_rows(table, h.positive?)
        w = K.width(table)
        out = []
        (0...rows.length).step(size) do |s|
          blk = rows[s, size]
          ds = blk.map { |i, r| row_digest(row_cells(r, cols, w, t, num, i)) }
          out << [blk[0][0].to_s, blk[-1][0].to_s, ordered_hash(ds)]
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TOTAL_BLOCK_HASHES, [table, size, options])
        raise
      end
    end
  end
end
