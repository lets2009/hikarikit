# frozen_string_literal: true

module HikariKit
  module Codemap
    # コード変換表（旧コード→新コード）: 適用（ゆれの吸収・見つからないとき・1 対多の扱い）、検査（空・重複・1 対多・循環・連鎖）、
    # ひっくり返す・つなぐ（仕様は 説明書_データ移行モジュール.md）。表は「旧|新」の 2 列の行（足りない行は !INVALID@map:行）。
    module CodeMap
      B = HikariKit::Bizcore
      K = HikariKit::Migrate::Core
      CATCH = K::CATCH
      REASONS_MAP = { 1 => '旧コードが空です', 2 => '新コードが空です', 3 => '同じ行が重複しています',
                      4 => '同じ旧コードに別の新コードがあります（1対多）', 5 => '旧コードと新コードが同じです',
                      6 => '循環しています', 7 => '連鎖しています（新コードがさらに別のコードに変わります）' }.freeze
      APPLY_OPTS = %w[missing default dup fold header blank].freeze

      module_function

      def map_opts(options, allowed)
        o = K.parse_opts(options, allowed)
        r = {
          'missing' => K.opt_int(o, 'missing', 0, 3, 0), 'dup' => K.opt_int(o, 'dup', 0, 2, 0),
          'fold' => K.opt_int(o, 'fold', 0, 7, 0), 'header' => K.opt_int(o, 'header', 0, 1, 0),
          'blank' => K.opt_int(o, 'blank', 0, 1, 0), 'unmatched' => K.opt_int(o, 'unmatched', 0, 2, 0),
          'default' => o['default']
        }
        raise B.invalid('default', error_code: ErrorCodes::MISSING_DEFAULT) if r['missing'] == 3 && r['default'].nil?

        r
      end

      def load_map(table, header, label = 'map')
        K.check_table(table)
        out = []
        table.each_with_index do |r, idx|
          i = idx + 1
          next if header.positive? && i == 1
          raise B.invalid("#{label}:#{i}", error_code: ErrorCodes::SHORT_MAP_ROW) if r.length < 2

          out << [i, r[0], r[1]]
        end
        out
      end

      def index_of(entries, fold)
        idx = {}
        entries.each { |_, old, new| (idx[K.fold_key(old, fold)] ||= []) << new }
        idx
      end

      def lookup(code, idx, o)
        return code if o['blank'].positive? && K.strip(code).empty?

        key = K.fold_key(code, o['fold'])
        news = idx[key]
        if news.nil?
          m = o['missing']
          raise B.invalid(error_code: ErrorCodes::CODE_NOT_FOUND) if m.zero?
          return code if m == 1
          return '' if m == 2

          return o['default']
        end
        if news.uniq.length > 1
          raise B.invalid(error_code: ErrorCodes::CONFLICTING_MAPPING) if o['dup'].zero?

          return o['dup'] == 1 ? news[0] : news[-1]
        end
        news[0]
      end

      # 辺 旧→新（空・自分自身は除く）。[行, 旧キー, 新キー] の並び
      def graph(entries, fold)
        out = []
        entries.each do |i, old, new|
          a = K.fold_key(old, fold)
          b = K.fold_key(new, fold)
          out << [i, a, b] if !K.strip(old).empty? && !K.strip(new).empty? && a != b
        end
        out
      end

      # 強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数
      def scc(edges)
        adj = {}
        edges.each do |_, a, b|
          (adj[a] ||= []) << b
          adj[b] ||= []
        end
        index = {}
        low = {}
        onst = {}
        comp = {}
        stack = []
        counter = 0
        ncomp = 0
        sizes = {}
        adj.keys.sort.each do |root|
          next if index.key?(root)

          work = [[root, 0]]
          index[root] = low[root] = counter
          counter += 1
          stack << root
          onst[root] = true
          until work.empty?
            v, pi = work[-1]
            if pi < adj[v].length
              work[-1] = [v, pi + 1]
              w = adj[v][pi]
              if !index.key?(w)
                index[w] = low[w] = counter
                counter += 1
                stack << w
                onst[w] = true
                work << [w, 0]
              elsif onst[w]
                low[v] = [low[v], index[w]].min
              end
            else
              work.pop
              unless work.empty?
                u = work[-1][0]
                low[u] = [low[u], low[v]].min
              end
              if low[v] == index[v]
                n = 0
                loop do
                  w = stack.pop
                  onst.delete(w)
                  comp[w] = ncomp
                  n += 1
                  break if w == v
                end
                sizes[ncomp] = n
                ncomp += 1
              end
            end
          end
        end
        [comp, sizes]
      end

      # 変換表のキーのゆれをそろえる
      def normalize_key(code, fold)
        raise B.invalid(error_code: ComErrorCodes::BAD_ENUM) if fold.negative? || fold > 7

        K.fold_key(code, fold)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_NORMALIZE_KEY, [code, fold])
        raise
      end

      # 旧コードを新コードに変える（見つからないときの扱いを選ぶ）
      def apply(code, mp, options)
        o = map_opts(options, APPLY_OPTS)
        lookup(code, index_of(load_map(mp, o['header']), o['fold']), o)
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_APPLY, [code, mp, options])
        raise
      end

      # コードの一覧をまとめて変える
      def apply_all(codes, mp, options)
        o = map_opts(options, APPLY_OPTS)
        raise B.range_error(error_code: ErrorCodes::LIST_TOO_LONG) if codes.length > K::MAX_LIST

        idx = index_of(load_map(mp, o['header']), o['fold'])
        out = []
        codes.each_with_index do |c, i|
          begin
            out << lookup(c, idx, o)
          rescue *CATCH => e
            raise K.at(e, (i + 1).to_s)
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_APPLY_ALL, [codes, mp, options])
        raise
      end

      # 表の 1 列のコードを変える
      def apply_column(table, col, mp, options)
        o = map_opts(options, APPLY_OPTS)
        K.need_col(col)
        idx = index_of(load_map(mp, 0), o['fold'])
        K.check_table(table)
        out = []
        table.each_with_index do |row0, i|
          ri = i + 1
          row = row0.dup
          unless o['header'].positive? && ri == 1
            begin
              v = lookup(K.cell(row, col), idx, o)
            rescue *CATCH => e
              raise K.at(e, "#{ri}:#{col}")
            end
            row.concat([''] * (col - row.length)) if col > row.length
            row[col - 1] = v
          end
          out << row
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_APPLY_COLUMN, [table, col, mp, options])
        raise
      end

      # 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）
      def check(mp, options)
        o = map_opts(options, %w[fold header])
        ent = load_map(mp, o['header'])
        fold = o['fold']
        problems = []
        seen = {}
        news_of = {}
        ent.each do |_, old, new|
          (news_of[K.fold_key(old, fold)] ||= {})[K.fold_key(new, fold)] = true
        end
        edges = graph(ent, fold)
        comp, sizes = scc(edges)
        outgoing = {}
        edges.each { |_, a, _| outgoing[a] = true }
        ent.each do |i, old, new|
          ko = K.fold_key(old, fold)
          kn = K.fold_key(new, fold)
          blank_o = K.strip(old).empty?
          blank_n = K.strip(new).empty?
          problems << [i, 1, old, new] if blank_o
          problems << [i, 2, old, new] if blank_n
          unless blank_o
            problems << [i, 3, old, new] if seen.key?([ko, kn])
            seen[[ko, kn]] = i unless seen.key?([ko, kn])
            problems << [i, 4, old, new] if news_of[ko].length > 1
          end
          problems << [i, 5, old, new] if !blank_o && !blank_n && ko == kn
          next unless !blank_o && !blank_n && ko != kn

          if sizes[comp[ko]] >= 2 && comp[ko] == comp[kn]
            problems << [i, 6, old, new]
          elsif outgoing[kn]
            problems << [i, 7, old, new]
          end
        end
        problems.sort_by! { |p| [p[0], p[1]] }
        problems.map { |i, c, old, new| [i.to_s, old, new, c.to_s, REASONS_MAP[c]] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_CHECK, [mp, options])
        raise
      end

      # 変換表の循環を見つける
      def find_cycles(mp, options)
        o = map_opts(options, %w[fold header])
        edges = graph(load_map(mp, o['header']), o['fold'])
        comp, sizes = scc(edges)
        groups = {}
        comp.each { |node, c| (groups[c] ||= []) << node if sizes[c] >= 2 }
        ordered = groups.values.map(&:sort).sort_by { |m| m[0] }
        out = []
        ordered.each_with_index { |mem, n| mem.each { |m| out << [(n + 1).to_s, m] } }
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_FIND_CYCLES, [mp, options])
        raise
      end

      # 多対 1（別の旧コードが同じ新コードになる）を見つける
      def many_to_one(mp, options)
        o = map_opts(options, %w[fold header])
        by_new = {}
        load_map(mp, o['header']).each { |_, old, new| (by_new[new] ||= {})[K.fold_key(old, o['fold'])] = true }
        out = []
        by_new.keys.sort.each do |n|
          next if by_new[n].length < 2

          by_new[n].keys.sort.each { |old| out << [n, old] }
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_MANY_TO_ONE, [mp, options])
        raise
      end

      # 1 対多（同じ旧コードに別の新コードがある）を見つける
      def one_to_many(mp, options)
        o = map_opts(options, %w[fold header])
        by_old = {}
        load_map(mp, o['header']).each { |_, old, new| (by_old[K.fold_key(old, o['fold'])] ||= {})[new] = true }
        out = []
        by_old.keys.sort.each do |k|
          next if by_old[k].length < 2

          by_old[k].keys.sort.each { |n| out << [k, n] }
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_ONE_TO_MANY, [mp, options])
        raise
      end

      # 新から旧への表にひっくり返す
      def invert(mp, options)
        o = map_opts(options, %w[dup header])
        order = []
        olds = {}
        load_map(mp, o['header']).each do |i, old, new|
          raise B.invalid("map:#{i}", error_code: ErrorCodes::BLANK_CODE_IN_MAP) if K.strip(old).empty? || K.strip(new).empty?

          unless olds.key?(new)
            olds[new] = []
            order << new
          end
          next if olds[new].include?(old)

          olds[new] << old
          raise B.invalid("map:#{i}", error_code: ErrorCodes::CONFLICTING_MAPPING) if olds[new].length > 1 && o['dup'].zero?
        end
        order.map { |n| [n, o['dup'] != 2 ? olds[n][0] : olds[n][-1]] }
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_INVERT, [mp, options])
        raise
      end

      # 変換表に無いコード（抜け）を探す
      def unmapped(codes, mp, options)
        o = map_opts(options, %w[fold header])
        raise B.range_error(error_code: ErrorCodes::LIST_TOO_LONG) if codes.length > K::MAX_LIST

        keys = load_map(mp, o['header']).to_h { |_, old, _| [K.fold_key(old, o['fold']), true] }
        out = []
        seen = {}
        codes.each do |c|
          k = K.fold_key(c, o['fold'])
          next if keys.key?(k) || seen.key?(k)

          seen[k] = true
          out << k
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_UNMAPPED, [codes, mp, options])
        raise
      end

      # 使われていない旧コードを探す
      def unused(codes, mp, options)
        o = map_opts(options, %w[fold header])
        raise B.range_error(error_code: ErrorCodes::LIST_TOO_LONG) if codes.length > K::MAX_LIST

        used = codes.to_h { |c| [K.fold_key(c, o['fold']), true] }
        out = []
        seen = {}
        load_map(mp, o['header']).each do |_, old, _|
          k = K.fold_key(old, o['fold'])
          next if used.key?(k) || seen.key?(k)

          seen[k] = true
          out << k
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_UNUSED, [codes, mp, options])
        raise
      end

      # 2 つの変換表をつなぐ（旧→中間→新）
      def compose(a, b, options)
        o = map_opts(options, %w[unmatched dup fold])
        idx = index_of(load_map(b, 0, 'b'), o['fold'])
        out = []
        load_map(a, 0, 'a').each do |i, old, mid|
          news = idx[K.fold_key(mid, o['fold'])]
          if news.nil?
            next if o['unmatched'].zero?

            if o['unmatched'] == 1
              out << [old, mid]
              next
            end
            raise B.invalid("a:#{i}", error_code: ErrorCodes::UNMATCHED_MIDDLE)
          end
          if news.uniq.length > 1
            raise B.invalid("a:#{i}", error_code: ErrorCodes::CONFLICTING_MAPPING) if o['dup'].zero?

            out << [old, o['dup'] == 1 ? news[0] : news[-1]]
          else
            out << [old, news[0]]
          end
        end
        out
      rescue ErrorCoded => look_err
        ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_MAP_COMPOSE, [a, b, options])
        raise
      end
    end
  end
end
