package com.mileagetechno.hikarikit.doitsu

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.nayose.Nayose

/** 2 件の似ている度合いの点数。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。 */
object Score {
    internal val KINDS = listOf("exact", "company", "person", "kana", "address", "phone", "postal", "similar")
    private val FIELD = Regex("([1-9][0-9]{0,8}):([a-z]+):([1-9][0-9]{0,3})")
    private val BLOCK = Regex("([1-9][0-9]{0,8}):([a-z]+):([1-9][0-9]?)")
    private val THRESHOLD = Regex("[1-9][0-9]{0,2}")
    private val MAX_PAIRS = Regex("[1-9][0-9]{0,7}")

    private const val MAX_FIELDS = 100
    private const val MAX_BLOCKS = 10
    private const val MAX_WEIGHT = 1000
    private const val MAX_BLOCK_LEN = 20
    private const val MAX_PAIRS_LIMIT = 10000000
    private const val DEFAULT_THRESHOLD = 80
    private const val DEFAULT_MAX_PAIRS = 1000000

    internal fun bad(code: String, msg: String): HikariKitDoitsuException = HikariKitDoitsuException(msg, code)

    /** fields・block の 1 項目。 */
    internal class Fld(val col: Int, val kind: String, val num: Int)

    internal class Spec {
        val fields = ArrayList<Fld>()
        val block = ArrayList<Fld>()
        var threshold = DEFAULT_THRESHOLD
        var maxPairs = DEFAULT_MAX_PAIRS
    }

    internal fun parseSpec(spec: String, vararg allowed: String): Spec {
        val seen = HashMap<String, String>()
        for (part in spec.split(";")) {
            val i = part.indexOf('=')
            if (i < 0) throw bad(DoitsuErrorCodes.SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ")
            val name = part.substring(0, i)
            if (name !in allowed || seen.containsKey(name)) throw bad(DoitsuErrorCodes.BAD_SPEC_NAME, "spec の名前が不正です: $name")
            seen[name] = part.substring(i + 1)
        }
        val fv = seen["fields"] ?: throw bad(DoitsuErrorCodes.MISSING_FIELDS, "spec に fields がありません")
        val s = Spec()
        for (x in fv.split(",")) {
            val m = FIELD.matchEntire(x)
            if (m == null || m.groupValues[2] !in KINDS || m.groupValues[3].toInt() > MAX_WEIGHT) {
                throw bad(DoitsuErrorCodes.BAD_FIELDS, "fields は 列:種類:重み を , でつなぐ")
            }
            s.fields.add(Fld(m.groupValues[1].toInt(), m.groupValues[2], m.groupValues[3].toInt()))
        }
        if (s.fields.size > MAX_FIELDS) throw bad(DoitsuErrorCodes.TOO_MANY_FIELDS, "fields が多すぎます")
        seen["threshold"]?.let { v ->
            if (!THRESHOLD.matches(v) || v.toInt() > 100) throw bad(DoitsuErrorCodes.BAD_THRESHOLD, "threshold は 1〜100")
            s.threshold = v.toInt()
        }
        seen["block"]?.let { bv ->
            for (x in bv.split(",")) {
                val m = BLOCK.matchEntire(x)
                if (m == null || m.groupValues[2] !in KINDS || m.groupValues[3].toInt() > MAX_BLOCK_LEN) {
                    throw bad(DoitsuErrorCodes.BAD_BLOCK, "block は 列:種類:長さ を , でつなぐ")
                }
                s.block.add(Fld(m.groupValues[1].toInt(), m.groupValues[2], m.groupValues[3].toInt()))
            }
            if (s.block.size > MAX_BLOCKS) throw bad(DoitsuErrorCodes.TOO_MANY_BLOCKS, "block が多すぎます")
        }
        seen["max_pairs"]?.let { v ->
            if (!MAX_PAIRS.matches(v) || v.toInt() > MAX_PAIRS_LIMIT) throw bad(DoitsuErrorCodes.BAD_MAX_PAIRS, "max_pairs は 1〜10000000")
            s.maxPairs = v.toInt()
        }
        return s
    }

    internal fun cell(row: List<String>, col: Int): String = if (col <= row.size) row[col - 1] else ""

    private fun digits(s: String): String {
        val sb = StringBuilder()
        for (c0 in s) {
            var c = c0
            if (c in '０'..'９') c = (c.code - 0xFEE0).toChar()
            if (c in '0'..'9') sb.append(c)
        }
        return sb.toString()
    }

    /** 種類に応じた正規化。空の文字列は「比べない」。 */
    internal fun normalize(kind: String, v: String): String {
        when (kind) {
            "exact" -> return v
            "company" -> return Nayose.normalizeCompany(v, Nayose.STANDARD, Nayose.CORP_REMOVE)
            "person" -> return Nayose.normalizePerson(v, Nayose.STANDARD)
            "kana" -> return Nayose.normalizeKana(v, Nayose.LOOSE)
            "address" -> return Nayose.normalizeAddress(v, Nayose.STANDARD)
            "similar" -> return Nayose.normalizeText(v, Nayose.STANDARD)
        }
        var d = digits(v)
        if (kind == "phone") {
            var k = 0
            while (k < v.length && (v[k] == ' ' || v[k] == '　')) k++
            if (k < v.length && (v[k] == '+' || v[k] == '＋') && d.startsWith("81")) d = "0" + d.substring(2)
            return d
        }
        return if (d.length == 7) d else ""
    }

    /** レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域）。 */
    internal fun lev(a0: IntArray, b0: IntArray): Int {
        var a = a0
        var b = b0
        if (a.size < b.size) {
            val t = a
            a = b
            b = t
        }
        var prev = IntArray(b.size + 1) { it }
        var cur = IntArray(b.size + 1)
        for (i in 1..a.size) {
            cur[0] = i
            for (j in 1..b.size) {
                val cost = if (a[i - 1] == b[j - 1]) 0 else 1
                var v = prev[j] + 1
                if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1
                if (prev[j - 1] + cost < v) v = prev[j - 1] + cost
                cur[j] = v
            }
            val t = prev
            prev = cur
            cur = t
        }
        return prev[b.size]
    }

    private fun similar(a: IntArray, b: IntArray): Int {
        val n = maxOf(a.size, b.size)
        return 100 * (n - lev(a, b)) / n
    }

    private fun firstDigit(s: IntArray): Int {
        for (i in s.indices) if (s[i] >= '0'.code && s[i] <= '9'.code) return i
        return s.size
    }

    /** 正規化ずみの空でない 2 つの値の点（0〜100）。 */
    private fun points(kind: String, sa: String, sb: String, a: IntArray, b: IntArray): Int {
        when (kind) {
            "exact" -> return if (sa == sb) 100 else 0
            "phone" -> {
                if (sa == sb) return 100
                return if (sa.length >= 4 && sb.length >= 4 && sa.substring(sa.length - 4) == sb.substring(sb.length - 4)) 30 else 0
            }
            "postal" -> {
                if (sa == sb) return 100
                return if (sa.substring(0, 3) == sb.substring(0, 3)) 30 else 0
            }
            "address" -> {
                if (sa == sb) return 100
                val da = firstDigit(a)
                val db = firstDigit(b)
                val noA = da == a.size
                val noB = db == b.size
                val ta = a.copyOfRange(da, a.size)
                val tb = b.copyOfRange(db, b.size)
                if ((noA && noB) || ta.contentEquals(tb)) return similar(a, b)
                return if (a.copyOfRange(0, da).contentEquals(b.copyOfRange(0, db))) 50 else 0
            }
        }
        return similar(a, b)
    }

    /** 1 件ぶんの正規化ずみの値（fields の順）。 */
    internal class NormRow(row: List<String>, fields: List<Fld>) {
        val s: Array<String> = Array(fields.size) { normalize(fields[it].kind, cell(row, fields[it].col)) }
        val cp: Array<IntArray> = Array(fields.size) { s[it].codePoints().toArray() }
    }

    /** 点数を返し、項目ごとの点を [per] に入れる（比べなかった項目は -1）。 */
    internal fun score(a: NormRow, b: NormRow, fields: List<Fld>, per: IntArray): Int {
        var total = 0L
        var wsum = 0L
        for (i in per.indices) {
            if (a.s[i].isEmpty() || b.s[i].isEmpty()) {
                per[i] = -1
                continue
            }
            val f = fields[i]
            val p = points(f.kind, a.s[i], b.s[i], a.cp[i], b.cp[i])
            per[i] = p
            total += p.toLong() * f.num
            wsum += f.num
        }
        return if (wsum == 0L) 0 else (total / wsum).toInt()
    }

    internal fun detail(columns: List<Int>, points: List<Int?>): String =
        columns.indices.joinToString(",") { "${columns[it]}:${points[it]?.toString() ?: "-"}" }

    internal fun detail(fields: List<Fld>, per: IntArray): String =
        detail(per.indices.map { fields[it].col }, per.map { if (it < 0) null else it })

    /** 1 件 [a]・[b]（文字列の並び）を spec（`fields=列:種類:重み,…`）で比べる。spec が不正なら例外。 */
    fun pair(a: List<String>, b: List<String>, spec: String): PairScore {
        try {
            return pairImpl(a, b, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DoitsuErrorCodes.LOOK_SCORE_PAIR, arrayOf<Any?>(a, b, spec))
        }
    }

    private fun pairImpl(a: List<String>, b: List<String>, spec: String): PairScore {
        val sp = parseSpec(spec, "fields")
        val per = IntArray(sp.fields.size)
        val s = score(NormRow(a, sp.fields), NormRow(b, sp.fields), sp.fields, per)
        return PairScore(s, sp.fields.map { it.col }, per.map { if (it < 0) null else it })
    }
}
