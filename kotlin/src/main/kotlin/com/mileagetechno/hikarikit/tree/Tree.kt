package com.mileagetechno.hikarikit.tree

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import java.math.BigInteger

/**
 * 親子の表（診断・循環・根・子・子孫・祖先・パス・深さ・葉・最小共通祖先・深さ優先の番号づけ・下から積み上げ）。
 * 表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。
 * 仕様は docs/hierarchy.md・docs/hierarchy-design.md。再帰は使わない（深い階層でも落ちない）。
 */
object Tree {
    /** dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）。 */
    private const val OUTLINE_CHARS = 10000000

    /** 文字列をコードポイント順に比べる（Python の str の比べと同じ）。 */
    private val CP: Comparator<String> = Comparator { a, b ->
        var i = 0
        var j = 0
        var res = 0
        var done = false
        while (i < a.length && j < b.length) {
            val x = a.codePointAt(i)
            val y = b.codePointAt(j)
            if (x != y) {
                res = if (x < y) -1 else 1
                done = true
                break
            }
            i += Character.charCount(x)
            j += Character.charCount(y)
        }
        if (done) {
            res
        } else if (i < a.length) {
            1
        } else if (j < b.length) {
            -1
        } else {
            0
        }
    }

    /** 深さ優先の 1 件（id・深さ（根が 1）・番号 '1.2.3' か null）。 */
    private class Node(val id: String, val dep: Int, val num: String?)

    /** 深さ優先（先に親）で返す。nums=false なら番号は作らない。 */
    private fun preorder(t: Load, sort: Int, nums: Boolean): List<Node> {
        var roots: List<String> = t.roots
        var kids: Map<String, List<String>> = t.kids
        if (sort != 0) {
            roots = t.roots.sortedWith(CP)
            val m = HashMap<String, List<String>>()
            for (e in t.kids.entries) {
                m[e.key] = e.value.sortedWith(CP)
            }
            kids = m
        }
        val out = ArrayList<Node>()
        val stack = ArrayList<Node>()
        var used = 0L
        for (i in roots.size - 1 downTo 0) {
            stack.add(Node(roots[i], 1, if (nums) (i + 1).toString() else null))
        }
        while (stack.isNotEmpty()) {
            val n = stack.removeAt(stack.size - 1)
            out.add(n)
            val ch = kids[n.id]!!
            for (i in ch.size - 1 downTo 0) {
                var nn: String? = null
                if (nums) {
                    nn = n.num + "." + (i + 1)
                    used += nn.length
                    if (used > OUTLINE_CHARS) {
                        throw HikariKitError.range("番号が長すぎます", TreeErrorCodes.OUTLINE_TOO_LONG)
                    }
                }
                stack.add(Node(ch[i], n.dep + 1, nn))
            }
        }
        return out
    }

    private fun need(t: Load, k: String) {
        if (!t.row.containsKey(k)) {
            throw HikariKitError.invalidMsg("表に無い id です", TreeErrorCodes.UNKNOWN_ID)
        }
    }

    private fun tree(table: List<List<String>>): Load = Load.load(Scaled.needRows(table))

    /** k の子孫（k を含まない）を深さ優先で。 */
    private fun descend(t: Load, k: String): List<String> {
        val out = ArrayList<String>()
        val stack = ArrayList<String>()
        val first = t.kids[k]!!
        for (i in first.size - 1 downTo 0) {
            stack.add(first[i])
        }
        while (stack.isNotEmpty()) {
            val u = stack.removeAt(stack.size - 1)
            out.add(u)
            val ch = t.kids[u]!!
            for (i in ch.size - 1 downTo 0) {
                stack.add(ch[i])
            }
        }
        return out
    }

    /** 親・祖父…の順の祖先。 */
    private fun up(t: Load, k: String): MutableList<String> {
        val out = ArrayList<String>()
        var p = t.par[k]
        while (p != null) {
            out.add(p)
            p = t.par[p]
        }
        return out
    }

    private fun need01(v: Int): Int {
        if (v < 0 || v > 1) {
            throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM)
        }
        return v
    }

    /** 診断。重複（DUPLICATE）・親が表に無い行（ORPHAN）・循環（CYCLE）を `[種類, id, 補足]` の表で返す。 */
    @JvmStatic
    fun check(table: List<List<String>>): List<List<String>> {
        try {
            return checkImpl(table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CHECK, arrayOf<Any?>(table))
        }
    }

    private fun checkImpl(table: List<List<String>>): List<List<String>> {
        val t = Load.load(Scaled.needRows(table), true)
        val out = ArrayList<List<String>>()
        for (k in t.ids) {
            if (t.dups.containsKey(k)) {
                out.add(row3("DUPLICATE", k, t.dups[k].toString()))
            }
        }
        for (k in t.orphans) {
            out.add(row3("ORPHAN", k, t.rawpar[k]!!))
        }
        for (k in t.ids) {
            if (t.cyc.contains(k)) {
                out.add(row3("CYCLE", k, ""))
            }
        }
        return out
    }

    private fun row3(a: String, b: String, c: String): List<String> {
        val r = ArrayList<String>()
        r.add(a)
        r.add(b)
        r.add(c)
        return r
    }

    /** 循環があるか。 */
    @JvmStatic
    fun hasCycle(table: List<List<String>>): Boolean = try {
        hasCycleImpl(table)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_HAS_CYCLE, arrayOf<Any?>(table))
    }

    private fun hasCycleImpl(table: List<List<String>>): Boolean = Load.load(Scaled.needRows(table), true).cyc.isNotEmpty()

    /** 循環に含まれる id（表の順）。 */
    @JvmStatic
    fun cycleMembers(table: List<List<String>>): List<String> {
        try {
            return cycleMembersImpl(table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CYCLE_MEMBERS, arrayOf<Any?>(table))
        }
    }

    private fun cycleMembersImpl(table: List<List<String>>): List<String> {
        val t = Load.load(Scaled.needRows(table), true)
        val out = ArrayList<String>()
        for (k in t.ids) {
            if (t.cyc.contains(k)) {
                out.add(k)
            }
        }
        return out
    }

    /** 根（表の順）。 */
    @JvmStatic
    fun roots(table: List<List<String>>): List<String> = try {
        rootsImpl(table)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ROOTS, arrayOf<Any?>(table))
    }

    private fun rootsImpl(table: List<List<String>>): List<String> = ArrayList(tree(table).roots)

    /** 親が表に無い行（表の順）。 */
    @JvmStatic
    fun orphans(table: List<List<String>>): List<String> = try {
        orphansImpl(table)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ORPHANS, arrayOf<Any?>(table))
    }

    private fun orphansImpl(table: List<List<String>>): List<String> = ArrayList(tree(table).orphans)

    /** 子（表の順）。 */
    @JvmStatic
    fun children(table: List<List<String>>, id: String): List<String> {
        try {
            return childrenImpl(table, id)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_CHILDREN, arrayOf<Any?>(table, id))
        }
    }

    private fun childrenImpl(table: List<List<String>>, id: String): List<String> {
        val t = tree(table)
        need(t, id)
        return ArrayList(t.kids[id]!!)
    }

    /** 子孫（深さ優先）。includeSelf なら先頭に自分を含める。 */
    @JvmStatic
    fun descendants(table: List<List<String>>, id: String, includeSelf: Boolean): List<String> {
        try {
            return descendantsImpl(table, id, includeSelf)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DESCENDANTS, arrayOf<Any?>(table, id, includeSelf))
        }
    }

    private fun descendantsImpl(table: List<List<String>>, id: String, includeSelf: Boolean): List<String> {
        val t = tree(table)
        need(t, id)
        val out = ArrayList<String>()
        if (includeSelf) {
            out.add(id)
        }
        out.addAll(descend(t, id))
        return out
    }

    /** 祖先（親から根の順）。 */
    @JvmStatic
    fun ancestors(table: List<List<String>>, id: String): List<String> {
        try {
            return ancestorsImpl(table, id)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ANCESTORS, arrayOf<Any?>(table, id))
        }
    }

    private fun ancestorsImpl(table: List<List<String>>, id: String): List<String> {
        val t = tree(table)
        need(t, id)
        return up(t, id)
    }

    /** 根から id までの表示名（3 列目。空なら id）を sep でつないだ文字列。 */
    @JvmStatic
    fun path(table: List<List<String>>, id: String, sep: String): String {
        try {
            return pathImpl(table, id, sep)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_PATH, arrayOf<Any?>(table, id, sep))
        }
    }

    private fun pathImpl(table: List<List<String>>, id: String, sep: String): String {
        val t = tree(table)
        need(t, id)
        val chain = ArrayList<String>()
        chain.add(id)
        chain.addAll(up(t, id))
        chain.reverse()
        val sb = StringBuilder()
        for (i in chain.indices) {
            if (i > 0) {
                sb.append(sep)
            }
            val r = t.row[chain[i]]!!
            sb.append(if (r.size >= 3 && r[2].isNotEmpty()) r[2] else chain[i])
        }
        return sb.toString()
    }

    /** 深さ（根が base。base は 0 か 1）。 */
    @JvmStatic
    fun depth(table: List<List<String>>, id: String, base: Int): Int {
        try {
            return depthImpl(table, id, base)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DEPTH, arrayOf<Any?>(table, id, base))
        }
    }

    private fun depthImpl(table: List<List<String>>, id: String, base: Int): Int {
        val t = tree(table)
        val b = need01(base)
        need(t, id)
        return up(t, id).size + b
    }

    /** 葉か。 */
    @JvmStatic
    fun isLeaf(table: List<List<String>>, id: String): Boolean {
        try {
            return isLeafImpl(table, id)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_IS_LEAF, arrayOf<Any?>(table, id))
        }
    }

    private fun isLeafImpl(table: List<List<String>>, id: String): Boolean {
        val t = tree(table)
        need(t, id)
        return t.kids[id]!!.isEmpty()
    }

    /** 葉（深さ優先の順）。 */
    @JvmStatic
    fun leaves(table: List<List<String>>): List<String> {
        try {
            return leavesImpl(table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_LEAVES, arrayOf<Any?>(table))
        }
    }

    private fun leavesImpl(table: List<List<String>>): List<String> {
        val t = tree(table)
        val out = ArrayList<String>()
        for (n in preorder(t, 0, false)) {
            if (t.kids[n.id]!!.isEmpty()) {
                out.add(n.id)
            }
        }
        return out
    }

    /** 部分木の大きさ（自分を含む）。 */
    @JvmStatic
    fun subtreeSize(table: List<List<String>>, id: String): Int {
        try {
            return subtreeSizeImpl(table, id)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_SUBTREE_SIZE, arrayOf<Any?>(table, id))
        }
    }

    private fun subtreeSizeImpl(table: List<List<String>>, id: String): Int {
        val t = tree(table)
        need(t, id)
        return 1 + descend(t, id).size
    }

    /** id が ancestor の子孫か（自分自身は false）。 */
    @JvmStatic
    fun isDescendant(table: List<List<String>>, id: String, ancestor: String): Boolean {
        try {
            return isDescendantImpl(table, id, ancestor)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_IS_DESCENDANT, arrayOf<Any?>(table, id, ancestor))
        }
    }

    private fun isDescendantImpl(table: List<List<String>>, id: String, ancestor: String): Boolean {
        val t = tree(table)
        need(t, id)
        need(t, ancestor)
        return up(t, id).contains(ancestor)
    }

    /** 最小共通祖先（自分自身も含む）。無ければ null。 */
    @JvmStatic
    fun lowestCommonAncestor(table: List<List<String>>, a: String, b: String): String? {
        try {
            return lowestCommonAncestorImpl(table, a, b)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_LOWEST_COMMON_ANCESTOR, arrayOf<Any?>(table, a, b))
        }
    }

    private fun lowestCommonAncestorImpl(table: List<List<String>>, a: String, b: String): String? {
        val t = tree(table)
        need(t, a)
        need(t, b)
        val sa = HashSet<String>()
        sa.add(a)
        sa.addAll(up(t, a))
        val chain = ArrayList<String>()
        chain.add(b)
        chain.addAll(up(t, b))
        for (k in chain) {
            if (sa.contains(k)) {
                return k
            }
        }
        return null
    }

    /** id の親を newParent に付け替えると循環になるか（newParent が空なら根にするので false）。 */
    @JvmStatic
    fun wouldCycle(table: List<List<String>>, id: String, newParent: String): Boolean {
        try {
            return wouldCycleImpl(table, id, newParent)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_WOULD_CYCLE, arrayOf<Any?>(table, id, newParent))
        }
    }

    private fun wouldCycleImpl(table: List<List<String>>, id: String, newParent: String): Boolean {
        val t = tree(table)
        need(t, id)
        if (newParent.isEmpty()) {
            return false
        }
        need(t, newParent)
        return newParent == id || up(t, newParent).contains(id)
    }

    /** 深さ優先の番号づけ `[番号, id, 深さ]`。sort が 1 なら兄弟を id のコードポイント順に並べる。 */
    @JvmStatic
    fun dfsOrder(table: List<List<String>>, sort: Int): List<List<String>> {
        try {
            return dfsOrderImpl(table, sort)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_DFS_ORDER, arrayOf<Any?>(table, sort))
        }
    }

    private fun dfsOrderImpl(table: List<List<String>>, sort: Int): List<List<String>> {
        val t = tree(table)
        val s = need01(sort)
        val out = ArrayList<List<String>>()
        for (n in preorder(t, s, true)) {
            out.add(row3(n.num!!, n.id, n.dep.toString()))
        }
        return out
    }

    /** 下から積み上げ。agg は 0 合計・1 件数・2 最大・3 最小。結果は `[id, 自分の値, 集計]`（深さ優先の順）。 */
    @JvmStatic
    fun rollup(table: List<List<String>>, agg: Int): List<List<String>> {
        try {
            return rollupImpl(table, agg)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TreeErrorCodes.LOOK_TREE_ROLLUP, arrayOf<Any?>(table, agg))
        }
    }

    private fun rollupImpl(table: List<List<String>>, agg: Int): List<List<String>> {
        val rows = Scaled.needRows(table)
        if (agg < 0 || agg > 3) {
            throw HikariKitError.invalidMsg("集計は 0〜3 です", ComErrorCodes.BAD_ENUM)
        }
        val t = Load.load(rows)
        val pk = ArrayList<String>()
        val pd = ArrayList<Scaled.Dec>()
        for (k in t.ids) {
            val r = t.row[k]!!
            if (r.size >= 3 && r[2].isNotEmpty()) {
                pk.add(k)
                pd.add(Scaled.parseDec(r[2]))
            }
        }
        var s = 0
        for (d in pd) {
            s = maxOf(s, d.sc)
        }
        val vals = HashMap<String, BigInteger>()
        for (i in pk.indices) {
            vals[pk[i]] = Scaled.rescale(pd[i].m, pd[i].sc, s)
        }
        val order = preorder(t, 0, false)
        val cnt = HashMap<String, Int>()
        val tot = HashMap<String, BigInteger>()
        val mx = HashMap<String, BigInteger?>()
        val mn = HashMap<String, BigInteger?>()
        for (k in t.ids) {
            val v = vals[k]
            cnt[k] = if (v != null) 1 else 0
            tot[k] = v ?: BigInteger.ZERO
            mx[k] = v
            mn[k] = v
        }
        for (i in order.size - 1 downTo 0) {
            val k = order[i].id
            val p = t.par[k] ?: continue
            cnt[p] = cnt[p]!! + cnt[k]!!
            tot[p] = tot[p]!!.add(tot[k]!!)
            val mxk = mx[k]
            if (mxk != null && (mx[p] == null || mxk > mx[p]!!)) {
                mx[p] = mxk
            }
            val mnk = mn[k]
            if (mnk != null && (mn[p] == null || mnk < mn[p]!!)) {
                mn[p] = mnk
            }
        }
        val out = ArrayList<List<String>>()
        for (n in order) {
            val k = n.id
            val own = if (vals.containsKey(k)) Scaled.fmtDec(vals[k]!!, s) else ""
            val tv: String = when (agg) {
                0 -> Scaled.fmtDec(Scaled.ck(tot[k]!!), s)
                1 -> cnt[k].toString()
                2 -> if (mx[k] != null) Scaled.fmtDec(mx[k]!!, s) else ""
                else -> if (mn[k] != null) Scaled.fmtDec(mn[k]!!, s) else ""
            }
            out.add(row3(k, own, tv))
        }
        return out
    }
}
