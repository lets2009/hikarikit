package com.mileagetechno.hikarikit.hiercode

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.ErrorKind
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Spec
import com.mileagetechno.hikarikit.tree.Load

/**
 * 階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）。
 * widths は段ごとの桁数（`2,2,3`。段は 8 まで・1 段 1〜6 桁・合計 24 まで）、sep は段の区切り（空・`- . / _ :`）、
 * pad が 1 なら全段を 0 で埋めた固定長、chars は digit か alnum（0-9 と大文字 A-Z）。段の番号は 1 以上（0 の段は無い）。
 * 木の読み込みには tree の部品を使う。再帰は使わない。
 */
object HierCode {
    private val SEPS: List<String> = listOf("", "-", ".", "/", "_", ":")
    private val HC_KNOWN: List<String> = listOf("widths", "sep", "pad", "chars")
    private val HC_REQUIRED: List<String> = listOf("widths")
    private const val LEVEL_MAX = 8
    private const val WIDTH_MAX = 6
    private const val TOTAL_MAX = 24
    private const val ALNUM = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

    private class Cfg(val w: IntArray, val sep: String, val pad: Int, val alnum: Boolean) {
        val k: Int = w.size
    }

    /** Python の `str.split(sep)` と同じ（末尾の空も残す）。 */
    private fun split(s: String, sep: String): List<String> {
        val out = ArrayList<String>()
        var st = 0
        while (true) {
            val i = s.indexOf(sep, st)
            if (i < 0) {
                out.add(s.substring(st))
                return out
            }
            out.add(s.substring(st, i))
            st = i + sep.length
        }
    }

    private fun cfg(spec: String): Cfg {
        val sp = Spec.parse(spec, HC_KNOWN, HC_REQUIRED)
        val ws = split(sp["widths"]!!, ",")
        for (w in ws) {
            if (!(w.length == 1 && w[0] >= '0' && w[0] <= '9')) {
                throw HikariKitError.invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BAD_WIDTHS)
            }
        }
        if (ws.size > LEVEL_MAX) {
            throw HikariKitError.invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BAD_WIDTHS)
        }
        val w = IntArray(ws.size)
        var sum = 0
        var mn = Int.MAX_VALUE
        var mx = 0
        for (i in w.indices) {
            w[i] = ws[i][0] - '0'
            sum += w[i]
            mn = minOf(mn, w[i])
            mx = maxOf(mx, w[i])
        }
        if (mn < 1 || mx > WIDTH_MAX || sum > TOTAL_MAX) {
            throw HikariKitError.invalid("widths", "widths の範囲が不正です", HiercodeErrorCodes.BAD_WIDTHS)
        }
        val sep = if (sp.containsKey("sep")) sp["sep"]!! else ""
        if (!SEPS.contains(sep)) {
            throw HikariKitError.invalid("sep", "sep が不正です", HiercodeErrorCodes.BAD_SEP)
        }
        val pad = Spec.specInt(sp, "pad", 0L, 1L, 0L).toInt()
        val ch = if (sp.containsKey("chars")) sp["chars"]!! else "digit"
        if (ch != "digit" && ch != "alnum") {
            throw HikariKitError.invalid("chars", "chars は digit か alnum です", HiercodeErrorCodes.BAD_CHARS)
        }
        return Cfg(w, sep, pad, ch == "alnum")
    }

    private fun okseg(s: String, w: Int, c: Cfg): Boolean {
        if (s.codePointCount(0, s.length) != w) {
            return false
        }
        for (i in 0 until s.length) {
            val ch = s[i]
            if (c.alnum) {
                if (ALNUM.indexOf(ch) < 0) {
                    return false
                }
            } else if (!(ch >= '0' && ch <= '9')) {
                return false
            }
        }
        return true
    }

    private fun bad(msg: String, code: String): HikariKitError = HikariKitError.invalidMsg(msg, code)

    private fun zeros(n: Int): String {
        val sb = StringBuilder()
        for (i in 0 until n) {
            sb.append('0')
        }
        return sb.toString()
    }

    private fun codePointsOf(s: String): IntArray {
        val out = IntArray(s.codePointCount(0, s.length))
        var i = 0
        var n = 0
        while (i < s.length) {
            val cp = s.codePointAt(i)
            out[n++] = cp
            i += Character.charCount(cp)
        }
        return out
    }

    /** コード → 段ごとの文字列のリスト。誤りは INVALID。 */
    private fun parseCode(code: String, c: Cfg): List<String> {
        if (code.isEmpty()) {
            throw bad("コードが空です", HiercodeErrorCodes.CODE_EMPTY)
        }
        val parts: List<String>
        if (c.sep.isNotEmpty()) {
            parts = split(code, c.sep)
        } else {
            val cps = codePointsOf(code)
            val n = cps.size
            var tot = 0
            val cuts = IntArray(c.w.size)
            for (i in c.w.indices) {
                tot += c.w[i]
                cuts[i] = tot
            }
            val len: Int
            if (c.pad == 1) {
                if (n != tot) {
                    throw bad("コードの長さが不正です", HiercodeErrorCodes.BAD_CODE_LENGTH)
                }
                len = c.k
            } else {
                var l = -1
                for (i in cuts.indices) {
                    if (cuts[i] == n) {
                        l = i + 1
                        break
                    }
                }
                if (l < 0) {
                    throw bad("コードの長さが不正です", HiercodeErrorCodes.BAD_CODE_LENGTH)
                }
                len = l
            }
            val ps = ArrayList<String>()
            var pos = 0
            for (i in 0 until len) {
                ps.add(String(cps, pos, c.w[i]))
                pos += c.w[i]
            }
            parts = ps
        }
        if (c.pad == 1) {
            if (parts.size != c.k) {
                throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT)
            }
        } else if (parts.size > c.k) {
            throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT)
        }
        for (i in parts.indices) {
            if (!okseg(parts[i], c.w[i], c)) {
                throw bad("段の書き方が不正です", HiercodeErrorCodes.BAD_SEGMENT)
            }
        }
        val segs = ArrayList<String>(parts)
        if (c.pad == 1) {
            while (segs.isNotEmpty() && segs[segs.size - 1] == zeros(c.w[segs.size - 1])) {
                segs.removeAt(segs.size - 1)
            }
        }
        if (segs.isEmpty()) {
            throw bad("コードが全部 0 です", HiercodeErrorCodes.ZERO_SEGMENT)
        }
        for (i in segs.indices) {
            if (segs[i] == zeros(c.w[i])) {
                throw bad("段が 0 です", HiercodeErrorCodes.ZERO_SEGMENT)
            }
        }
        return segs
    }

    private fun fmtCode(segs: List<String>, c: Cfg): String {
        val parts = ArrayList<String>(segs)
        if (c.pad == 1) {
            for (i in parts.size until c.k) {
                parts.add(zeros(c.w[i]))
            }
        }
        val sb = StringBuilder()
        for (i in parts.indices) {
            if (i > 0) {
                sb.append(c.sep)
            }
            sb.append(parts[i])
        }
        return sb.toString()
    }

    private fun segval(s: String, c: Cfg): Long = s.toLong(if (c.alnum) 36 else 10)

    private fun segstr(v: Long, w: Int, c: Cfg): String {
        val s = v.toString(if (c.alnum) 36 else 10).uppercase()
        if (s.length > w) {
            throw HikariKitError.range("段の桁数に入りません", HiercodeErrorCodes.SEGMENT_OVERFLOW)
        }
        return zeros(w - s.length) + s
    }

    /** コードが定義に合うか。定義（spec）の誤りは例外、コードの誤りは false。 */
    @JvmStatic
    fun validate(code: String, spec: String): Boolean {
        try {
            return validateImpl(code, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_VALIDATE, arrayOf<Any?>(code, spec))
        }
    }

    private fun validateImpl(code: String, spec: String): Boolean {
        val c = cfg(spec)
        try {
            parseCode(code, c)
            return true
        } catch (e: HikariKitError) {
            return false // parseCode が投げるのは場所なしの INVALID（コードの誤り）だけ
        }
    }

    /** 段数。 */
    @JvmStatic
    fun level(code: String, spec: String): Int {
        try {
            return levelImpl(code, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_LEVEL, arrayOf<Any?>(code, spec))
        }
    }

    private fun levelImpl(code: String, spec: String): Int {
        val c = cfg(spec)
        return parseCode(code, c).size
    }

    /** 段ごとの文字列。 */
    @JvmStatic
    fun segments(code: String, spec: String): List<String> {
        try {
            return segmentsImpl(code, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_SEGMENTS, arrayOf<Any?>(code, spec))
        }
    }

    private fun segmentsImpl(code: String, spec: String): List<String> {
        val c = cfg(spec)
        return parseCode(code, c)
    }

    /** 段ごとの文字列からコードを作る。 */
    @JvmStatic
    fun join(segments: List<String>, spec: String): String {
        try {
            return joinImpl(segments, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_JOIN, arrayOf<Any?>(segments, spec))
        }
    }

    private fun joinImpl(segments: List<String>, spec: String): String {
        val c = cfg(spec)
        val segs = Scaled.needList(segments)
        if (segs.isEmpty() || segs.size > c.k) {
            throw bad("段の数が不正です", HiercodeErrorCodes.BAD_LEVEL_COUNT)
        }
        for (i in segs.indices) {
            if (!okseg(segs[i], c.w[i], c) || segs[i] == zeros(c.w[i])) {
                throw bad("段の書き方が不正です", HiercodeErrorCodes.BAD_SEGMENT)
            }
        }
        return fmtCode(segs, c)
    }

    /** 親のコード。1 段なら null。 */
    @JvmStatic
    fun parent(code: String, spec: String): String? {
        try {
            return parentImpl(code, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_PARENT, arrayOf<Any?>(code, spec))
        }
    }

    private fun parentImpl(code: String, spec: String): String? {
        val c = cfg(spec)
        val segs = parseCode(code, c)
        if (segs.size == 1) {
            return null
        }
        return fmtCode(segs.subList(0, segs.size - 1), c)
    }

    /** 祖先のコード（親から最上位の順）。 */
    @JvmStatic
    fun ancestors(code: String, spec: String): List<String> {
        try {
            return ancestorsImpl(code, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_ANCESTORS, arrayOf<Any?>(code, spec))
        }
    }

    private fun ancestorsImpl(code: String, spec: String): List<String> {
        val c = cfg(spec)
        val segs = parseCode(code, c)
        val out = ArrayList<String>()
        for (k in segs.size - 1 downTo 1) {
            out.add(fmtCode(segs.subList(0, k), c))
        }
        return out
    }

    /** a が b の祖先か（自分自身は false）。 */
    @JvmStatic
    fun isAncestor(a: String, b: String, spec: String): Boolean {
        try {
            return isAncestorImpl(a, b, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_IS_ANCESTOR, arrayOf<Any?>(a, b, spec))
        }
    }

    private fun isAncestorImpl(a: String, b: String, spec: String): Boolean {
        val c = cfg(spec)
        val sa = parseCode(a, c)
        val sb = parseCode(b, c)
        return sa.size < sb.size && sb.subList(0, sa.size) == sa
    }

    private class Keyed(val segs: List<String>, val idx: Int, val code: String)

    private fun cmpSegs(a: List<String>, b: List<String>): Int {
        val n = minOf(a.size, b.size)
        for (i in 0 until n) {
            val c = a[i].compareTo(b[i])
            if (c != 0) {
                return c
            }
        }
        return a.size.compareTo(b.size)
    }

    /** 階層の順（親が子より先・同じ段は番号順）に並べる。同じ順のものは元の順。 */
    @JvmStatic
    fun sort(codes: List<String>, spec: String): List<String> {
        try {
            return sortImpl(codes, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_SORT, arrayOf<Any?>(codes, spec))
        }
    }

    private fun sortImpl(codes: List<String>, spec: String): List<String> {
        val c = cfg(spec)
        val cs = Scaled.needList(codes)
        val keyed = ArrayList<Keyed>()
        for (i in cs.indices) {
            keyed.add(Keyed(parseCode(cs[i], c), i, cs[i]))
        }
        keyed.sortWith(Comparator { x, y ->
            val r = cmpSegs(x.segs, y.segs)
            if (r != 0) r else x.idx.compareTo(y.idx)
        })
        val out = ArrayList<String>()
        for (k in keyed) {
            out.add(k.code)
        }
        return out
    }

    /** コードの一覧を `[コード, 親のコード（最上位なら空）]` の表にする。 */
    @JvmStatic
    fun toTable(codes: List<String>, spec: String): List<List<String>> {
        try {
            return toTableImpl(codes, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_TO_TABLE, arrayOf<Any?>(codes, spec))
        }
    }

    private fun toTableImpl(codes: List<String>, spec: String): List<List<String>> {
        val c = cfg(spec)
        val cs = Scaled.needList(codes)
        val out = ArrayList<List<String>>()
        for (x in cs) {
            val segs = parseCode(x, c)
            val r = ArrayList<String>()
            r.add(x)
            r.add(if (segs.size > 1) fmtCode(segs.subList(0, segs.size - 1), c) else "")
            out.add(r)
        }
        return out
    }

    /** 作業中の 1 件（id・自分の番号・親までの段）。 */
    private class Item(val id: String, val no: Int, val psegs: List<String>)

    /** 親子の表 `子|親|…` に、表の順の番号でコードをふる `[id, コード]`（深さ優先の順）。 */
    @JvmStatic
    fun fromTable(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return fromTableImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_FROM_TABLE, arrayOf<Any?>(table, spec))
        }
    }

    private fun fromTableImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val c = cfg(spec)
        val t = Load.load(Scaled.needRows(table))
        val out = ArrayList<List<String>>()
        val stack = ArrayList<Item>()
        for (i in t.roots.size - 1 downTo 0) {
            stack.add(Item(t.roots[i], i + 1, ArrayList()))
        }
        while (stack.isNotEmpty()) {
            val it = stack.removeAt(stack.size - 1)
            val len = it.psegs.size + 1
            if (len > c.k) {
                throw HikariKitError.range("段の数が多すぎます", HiercodeErrorCodes.TOO_MANY_LEVELS)
            }
            val segs = ArrayList<String>(it.psegs)
            segs.add(segstr(it.no.toLong(), c.w[len - 1], c))
            val r = ArrayList<String>()
            r.add(it.id)
            r.add(fmtCode(segs, c))
            out.add(r)
            val ch = t.kids[it.id]!!
            for (i in ch.size - 1 downTo 0) {
                stack.add(Item(ch[i], i + 1, segs))
            }
        }
        return out
    }

    /** parent の下の次の兄弟のコード。fill が 0 なら最大の次、1 なら空いている最小の番号。 */
    @JvmStatic
    fun nextSibling(codes: List<String>, parent: String, spec: String, fill: Int): String {
        try {
            return nextSiblingImpl(codes, parent, spec, fill)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, HiercodeErrorCodes.LOOK_CODE_NEXT_SIBLING, arrayOf<Any?>(codes, parent, spec, fill))
        }
    }

    private fun nextSiblingImpl(codes: List<String>, parent: String, spec: String, fill: Int): String {
        val c = cfg(spec)
        if (fill < 0 || fill > 1) {
            throw bad("fill は 0 か 1 です", ComErrorCodes.BAD_ENUM)
        }
        val cs = ArrayList<List<String>>()
        for (x in Scaled.needList(codes)) {
            cs.add(parseCode(x, c))
        }
        val psegs: List<String> = if (parent.isEmpty()) ArrayList() else parseCode(parent, c)
        val len = psegs.size + 1
        if (len > c.k) {
            throw HikariKitError.range("段の数が多すぎます", HiercodeErrorCodes.TOO_MANY_LEVELS)
        }
        val used = HashSet<Long>()
        var mx = 0L
        for (s in cs) {
            if (s.size == len && s.subList(0, len - 1) == psegs) {
                val v = segval(s[len - 1], c)
                used.add(v)
                mx = maxOf(mx, v)
            }
        }
        var v: Long
        if (fill == 0) {
            v = mx + 1
        } else {
            v = 1
            while (used.contains(v)) {
                v++
            }
        }
        val segs = ArrayList<String>(psegs)
        segs.add(segstr(v, c.w[len - 1], c))
        return fmtCode(segs, c)
    }
}
