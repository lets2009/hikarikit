package com.mileagetechno.hikarikit.tree

import com.mileagetechno.hikarikit.bizcore.HikariKitError

/**
 * 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。
 * 表は `子|親|…`（親が空なら根）。
 */
class Load private constructor() {
    /** 出てきた順の id（重複は最初の行だけ）。 */
    @JvmField
    val ids: MutableList<String> = ArrayList()

    /** id → 最初の行。 */
    @JvmField
    val row: MutableMap<String, List<String>> = HashMap()

    /** id → 出てきた回数（2 以上）。 */
    @JvmField
    val dups: MutableMap<String, Int> = HashMap()

    /** id → 表に書かれた親（そのまま）。 */
    @JvmField
    val rawpar: MutableMap<String, String> = HashMap()

    /** id → 親（根・親が表に無い行は null）。 */
    @JvmField
    val par: MutableMap<String, String?> = HashMap()

    /** 親が表に無い行（根として扱う）。 */
    @JvmField
    val orphans: MutableList<String> = ArrayList()

    /** 循環に含まれる id。 */
    @JvmField
    var cyc: Set<String> = HashSet()

    /** id → 子（表の順）。 */
    @JvmField
    val kids: MutableMap<String, MutableList<String>> = HashMap()

    /** 根（表の順）。 */
    @JvmField
    val roots: MutableList<String> = ArrayList()

    companion object {
        /** tolerant でない読み込み（重複・循環があれば INVALID）。 */
        @JvmStatic
        fun load(rows: List<List<String>>): Load = load(rows, false)

        /**
         * 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。
         * 重複した id は最初の行を採る。親が表に無い行（親なし扱い）は orphans に入れ、根として扱う。
         * tolerant でなくて重複・循環があれば INVALID。
         */
        @JvmStatic
        fun load(rows: List<List<String>>, tolerant: Boolean): Load {
            val t = Load()
            for (r in rows) {
                if (r.size < 2 || r[0].isEmpty()) {
                    throw HikariKitError.invalidMsg("行の形が不正です（子|親|…）", TreeErrorCodes.BAD_ROW)
                }
            }
            for (r in rows) {
                val k = r[0]
                if (t.row.containsKey(k)) {
                    val c = t.dups[k]
                    t.dups[k] = (c ?: 1) + 1
                    continue
                }
                t.row[k] = r
                t.ids.add(k)
                t.rawpar[k] = r[1]
            }
            for (k in t.ids) {
                val p = t.rawpar[k]!!
                if (p.isEmpty()) {
                    t.par[k] = null
                } else if (t.row.containsKey(p)) {
                    t.par[k] = p
                } else {
                    t.par[k] = null
                    t.orphans.add(k)
                }
            }
            t.cyc = cycleSet(t.ids, t.par)
            if (!tolerant && (t.dups.isNotEmpty() || t.cyc.isNotEmpty())) {
                throw HikariKitError.invalidMsg("id の重複か循環があります", TreeErrorCodes.DUP_OR_CYCLE)
            }
            for (k in t.ids) {
                t.kids[k] = ArrayList()
            }
            for (k in t.ids) {
                val p = t.par[k]
                if (p == null) {
                    t.roots.add(k)
                } else {
                    t.kids[p]!!.add(k)
                }
            }
            return t
        }

        /** 親をたどる辺でできる循環に含まれる id の集合。 */
        @JvmStatic
        fun cycleSet(ids: List<String>, par: Map<String, String?>): Set<String> {
            val state = HashMap<String, Int>()
            val cyc = HashSet<String>()
            for (s in ids) {
                if (state.containsKey(s)) {
                    continue
                }
                val path = ArrayList<String>()
                var u: String? = s
                while (u != null && !state.containsKey(u)) {
                    state[u] = 1
                    path.add(u)
                    u = par[u]
                }
                if (u != null && state[u] == 1) {
                    val j = path.indexOf(u)
                    cyc.addAll(path.subList(j, path.size))
                }
                for (v in path) {
                    state[v] = 2
                }
            }
            return cyc
        }
    }
}
