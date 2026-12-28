# frozen_string_literal: true

# 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。

require 'set'
require_relative '../bizcore'

require_relative '../bizcore/py'

module HikariKit
  module Tree
    module LoadLib
      Bz = HikariKit::Bizcore

      # 読み込んだ親子の表。ids は出てきた順の id（重複は最初の行だけ）、par は親（根なら None）、kids は子（表の順）。
      class Loaded
        attr_accessor :ids, :row, :dups, :rawpar, :par, :orphans, :cyc, :kids, :roots
      end

      # 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
      # 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
      # tolerant でなくて重複・循環があれば !INVALID。
      def self.load(rows, tolerant = false)
        t = Loaded.new()
        t.ids = []
        t.row = {}
        t.dups = {}  # id -> 出てきた回数（2 以上）
        t.rawpar = {}
        for r in Bz::Py.iter(rows)
          if r.length < 2 || r[0] == ''
            raise Bz.invalid(nil, '行の形が不正です（子|親|…）', error_code: ErrorCodes::BAD_ROW)
          end
        end
        for r in Bz::Py.iter(rows)
          k = r[0]
          if t.row.key?(k)
            t.dups[k] = t.dups.fetch(k, 1) + 1
            next
          end
          t.row[k] = r
          t.ids << k
          t.rawpar[k] = r[1]
        end
        t.par = {}
        t.orphans = []
        for k in t.ids
          p_ = t.rawpar[k]
          if p_ == ''
            t.par[k] = nil
          elsif t.row.key?(p_)
            t.par[k] = p_
          else
            t.par[k] = nil
            t.orphans << k
          end
        end
        t.cyc = LoadLib.cycle_set(t.ids, t.par)
        if !tolerant && (!t.dups.empty? || Bz::Py.t(t.cyc))
          raise Bz.invalid(nil, 'id の重複か循環があります', error_code: ErrorCodes::DUP_OR_CYCLE)
        end
        t.kids = t.ids.map { |k| [k, []] }.to_h
        t.roots = []
        for k in t.ids
          p_ = t.par[k]
          if p_.nil?
            t.roots << k
          else
            t.kids[p_] << k
          end
        end
        return t
      end

      # 親をたどる辺でできる循環に含まれる id の集合。
      def self.cycle_set(ids, par)
        state = {}
        cyc = Set.new
        for s in Bz::Py.iter(ids)
          if state.key?(s)
            next
          end
          path = []
          u = s
          while !u.nil? && !state.key?(u)
            state[u] = 1
            path << u
            u = par[u]
          end
          if !u.nil? && state[u] == 1
            j = path.index(u)
            cyc.merge(Bz::Py.slice(path, j, nil))
          end
          for v in path
            state[v] = 2
          end
        end
        return cyc
      end
    end
  end
end
