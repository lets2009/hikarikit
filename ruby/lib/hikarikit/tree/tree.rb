# frozen_string_literal: true

# tree.tree: 親子の表。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。

require 'set'
require_relative '../bizcore'
require_relative 'load'

require_relative '../bizcore/py'

module HikariKit
  module Tree
    module TreeLib
      Bz = HikariKit::Bizcore
      Sc = HikariKit::Bizcore::Scaled

      OUTLINE_CHARS = 10_000_000  # dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）
      def self._sorted_kids(t, sort)
        if sort == 0
          return [t.roots, t.kids]
        end
        return [t.roots.sort, t.kids.to_a.map { |k, v| [k, Bz::Py.iter(v).to_a.sort] }.to_h]
      end

      # [(id, 深さ（根が 1）, 番号 '1.2.3' か None)] を深さ優先（先に親）で返す。nums=False なら番号は作らない。
      def self._preorder(t, sort = 0, nums = false)
        roots, kids = TreeLib._sorted_kids(t, sort)
        out = []
        stack = []
        used = 0
        for i in (roots.length - 1).step(-1 + 1, -1)
          stack << [roots[i], 1, nums ? (i + 1).to_s : nil]
        end
        while !stack.empty?
          k, dep, num = stack.pop
          out << [k, dep, num]
          ch = kids[k]
          for i in (ch.length - 1).step(-1 + 1, -1)
            nn = nil
            if nums
              nn = num + '.' + (i + 1).to_s
              used += nn.length
              if used > OUTLINE_CHARS
                raise Bz.range_error('番号が長すぎます', error_code: ErrorCodes::OUTLINE_TOO_LONG)
              end
            end
            stack << [ch[i], dep + 1, nn]
          end
        end
        return out
      end

      def self._need(t, k)
        if !t.row.key?(k)
          raise Bz.invalid(nil, '表に無い id です', error_code: ErrorCodes::UNKNOWN_ID)
        end
        nil
      end

      def self._tree(table)
        return LoadLib.load(Sc.need_rows(table))
      end

      # k の子孫（k を含まない）を深さ優先で。
      def self._descend(t, k)
        out = []
        stack = Bz::Py.iter(t.kids[k]).reverse_each.map { |x| x }
        while !stack.empty?
          u = stack.pop
          out << u
          stack.concat(Bz::Py.iter(t.kids[u]).to_a.reverse)
        end
        return out
      end

      def self._up(t, k)
        out = []
        p_ = t.par[k]
        while !p_.nil?
          out << p_
          p_ = t.par[p_]
        end
        return out
      end

      def self._need01(v)
        if v < 0 || v > 1
          raise Bz.invalid(nil, '0 か 1 です', error_code: ComErrorCodes::BAD_ENUM)
        end
        return v
      end

      # 親子の表（tree.tree.*）。
      class Tree
        def self.check(table)
          t = LoadLib.load(Sc.need_rows(table), true)
          out = []
          for k in t.ids
            if t.dups.key?(k)
              out << ['DUPLICATE', k, t.dups[k].to_s]
            end
          end
          for k in t.orphans
            out << ['ORPHAN', k, t.rawpar[k]]
          end
          for k in t.ids
            if Bz::Py.in?(k, t.cyc)
              out << ['CYCLE', k, '']
            end
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_CHECK, [table])
          raise
        end

        def self.has_cycle(table)
          return Bz::Py.t(LoadLib.load(Sc.need_rows(table), true).cyc)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_HAS_CYCLE, [table])
          raise
        end

        def self.cycle_members(table)
          t = LoadLib.load(Sc.need_rows(table), true)
          return t.ids.select { |k| Bz::Py.in?(k, t.cyc) }.map { |k| k }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_CYCLE_MEMBERS, [table])
          raise
        end

        def self.roots(table)
          return TreeLib._tree(table).roots.dup
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_ROOTS, [table])
          raise
        end

        def self.orphans(table)
          return TreeLib._tree(table).orphans.dup
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_ORPHANS, [table])
          raise
        end

        def self.children(table, id_)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          return Bz::Py.iter(t.kids[id_]).to_a.dup
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_CHILDREN, [table, id_])
          raise
        end

        def self.descendants(table, id_, include_self)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          return (Bz::Py.t(include_self) ? [id_] : []) + TreeLib._descend(t, id_)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_DESCENDANTS, [table, id_, include_self])
          raise
        end

        def self.ancestors(table, id_)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          return TreeLib._up(t, id_)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_ANCESTORS, [table, id_])
          raise
        end

        def self.path(table, id_, sep)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          label = lambda do |k; r|
            r = t.row[k]
            return (r.length >= 3 && r[2] != '') ? r[2] : k
          end
          chain = [id_] + TreeLib._up(t, id_)
          chain.reverse!
          return chain.map { |k| label.call(k) }.join(sep)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_PATH, [table, id_, sep])
          raise
        end

        def self.depth(table, id_, base)
          t = TreeLib._tree(table)
          b = TreeLib._need01(base)
          TreeLib._need(t, id_)
          return TreeLib._up(t, id_).length + b
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_DEPTH, [table, id_, base])
          raise
        end

        def self.is_leaf(table, id_)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          return !Bz::Py.t(t.kids[id_])
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_IS_LEAF, [table, id_])
          raise
        end

        def self.leaves(table)
          t = TreeLib._tree(table)
          return TreeLib._preorder(t).select { |k, _, _| !Bz::Py.t(t.kids[k]) }.map { |k, _, _| k }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_LEAVES, [table])
          raise
        end

        def self.subtree_size(table, id_)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          return 1 + TreeLib._descend(t, id_).length
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_SUBTREE_SIZE, [table, id_])
          raise
        end

        def self.is_descendant(table, id_, ancestor)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          TreeLib._need(t, ancestor)
          return TreeLib._up(t, id_).include?(ancestor)
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_IS_DESCENDANT, [table, id_, ancestor])
          raise
        end

        def self.lowest_common_ancestor(table, a, b)
          t = TreeLib._tree(table)
          TreeLib._need(t, a)
          TreeLib._need(t, b)
          sa = Set.new(([a] + TreeLib._up(t, a)))
          for k in ([b] + TreeLib._up(t, b))
            if sa.include?(k)
              return k
            end
          end
          return nil
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_LOWEST_COMMON_ANCESTOR, [table, a, b])
          raise
        end

        def self.would_cycle(table, id_, new_parent)
          t = TreeLib._tree(table)
          TreeLib._need(t, id_)
          if new_parent == ''
            return false
          end
          TreeLib._need(t, new_parent)
          return (new_parent == id_ || TreeLib._up(t, new_parent).include?(id_))
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_WOULD_CYCLE, [table, id_, new_parent])
          raise
        end

        def self.dfs_order(table, sort)
          t = TreeLib._tree(table)
          s = TreeLib._need01(sort)
          return TreeLib._preorder(t, s, true).map { |k, dep, num| [num, k, dep.to_s] }
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_DFS_ORDER, [table, sort])
          raise
        end

        def self.rollup(table, agg)
          rows = Sc.need_rows(table)
          if agg < 0 || agg > 3
            raise Bz.invalid(nil, '集計は 0〜3 です', error_code: ComErrorCodes::BAD_ENUM)
          end
          t = LoadLib.load(rows)
          vals = {}
          ps = []
          for k in t.ids
            r = t.row[k]
            if r.length >= 3 && r[2] != ''
              ps << [k] + Sc.parse_dec(r[2])
            end
          end
          s = (ps.map { |_, _, sc| sc }.max || 0)
          for k, m, sc in ps
            vals[k] = Sc.rescale(m, sc, s)
          end
          order = TreeLib._preorder(t)
          # 子の合計を親へ（先祖が先に出る順の逆）
          cnt = t.ids.map { |k| [k, (vals.key?(k)) ? 1 : 0] }.to_h
          tot = t.ids.map { |k| [k, vals.fetch(k, 0)] }.to_h
          mx = t.ids.map { |k| [k, vals[k]] }.to_h
          mn = t.ids.map { |k| [k, vals[k]] }.to_h
          for k, _, _ in order.reverse_each
            p_ = t.par[k]
            if p_.nil?
              next
            end
            cnt[p_] += cnt[k]
            tot[p_] += tot[k]
            if !mx[k].nil? && (mx[p_].nil? || mx[k] > mx[p_])
              mx[p_] = mx[k]
            end
            if !mn[k].nil? && (mn[p_].nil? || mn[k] < mn[p_])
              mn[p_] = mn[k]
            end
          end
          out = []
          for k, _, _ in order
            own = (vals.key?(k)) ? Sc.fmt_dec(vals[k], s) : ''
            if agg == 0
              tv = Sc.fmt_dec(Sc.ck(tot[k]), s)
            elsif agg == 1
              tv = cnt[k].to_s
            elsif agg == 2
              tv = (!mx[k].nil?) ? Sc.fmt_dec(mx[k], s) : ''
            else
              tv = (!mn[k].nil?) ? Sc.fmt_dec(mn[k], s) : ''
            end
            out << [k, own, tv]
          end
          return out
        rescue ErrorCoded => look_err
          ComErrorDetail.refine(look_err, ErrorCodes, :LOOK_TREE_ROLLUP, [table, agg])
          raise
        end
      end
    end
  end
end
