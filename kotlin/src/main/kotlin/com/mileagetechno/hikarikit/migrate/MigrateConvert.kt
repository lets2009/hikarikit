package com.mileagetechno.hikarikit.migrate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.date.Wareki
import com.mileagetechno.hikarikit.datestext.DateText
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN
import com.mileagetechno.hikarikit.migrate.MigrateCore.cell
import com.mileagetechno.hikarikit.migrate.MigrateCore.isDig
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import com.mileagetechno.hikarikit.nayose.Nayose
import com.mileagetechno.hikarikit.number.CheckDigits
import com.mileagetechno.hikarikit.number.PhoneNumbers
import com.mileagetechno.hikarikit.text.Cp932
import com.mileagetechno.hikarikit.text.Kana
import java.time.LocalDate
import java.util.TreeMap

/**
 * 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（関数 id `migrate.convert.*`）。
 * 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
 */
object MigrateConvert {
    // 文字列の == を並べると Kotlin が文字列の switch にして、あり得ない分岐を作るので、集合で調べる
    private val LEN_KINDS: Set<String> = hashSetOf("chars", "cp932", "utf8")
    private val NUM_KINDS: Set<String> = hashSetOf("decimal", "int")
    // ---- 引数の仕様: I 整数・S 文字列（空を許す）・N 文字列（空は不可）・E 候補から選ぶ
    private class ArgSpec(
        val type: Char,
        val lo: Long,
        val hi: Long,
        val idef: Long,
        val hasIdef: Boolean,
        val sdef: String?, // null は必須
        val cands: List<String>?,
    )

    private fun ia(lo: Long, hi: Long): ArgSpec = ArgSpec('I', lo, hi, 0, false, null, null)

    private fun ia(lo: Long, hi: Long, d: Long): ArgSpec = ArgSpec('I', lo, hi, d, true, null, null)

    private fun sa(d: String?): ArgSpec = ArgSpec('S', 0, 0, 0, false, d, null)

    private fun na(d: String?): ArgSpec = ArgSpec('N', 0, 0, 0, false, d, null)

    private fun ea(d: String, vararg c: String): ArgSpec = ArgSpec('E', 0, 0, 0, false, d, c.toList())

    /** 変換の関数。p は [normParams] の結果（整数は Int・ほかは String）。 */
    private class Kind(
        val spec: Array<ArgSpec>,
        val readsNumber: Boolean, // 値が空のゆれなら空にする（読み取りの種類か）
        val fn: ((String, Array<Any?>) -> String)?, // null は apply だけ（concat）
    )

    private val KINDS: MutableMap<String, Kind> = TreeMap()

    private fun kind(name: String, rn: Boolean, fn: ((String, Array<Any?>) -> String)?, vararg spec: ArgSpec) {
        KINDS[name] = Kind(arrayOf(*spec), rn, fn)
    }

    private fun pi(p: Array<Any?>, k: Int): Int = p[k] as Int

    private fun ps(p: Array<Any?>, k: Int): String = p[k] as String

    private fun parseDate(t: String): LocalDate = DateText.parseDate(strip(t))

    private val UNITS: List<String> = listOf("chars", "cp932", "utf8")

    init {
        kind("copy", false, { t, _ -> t })
        kind("trim", false, { t, _ -> strip(t) })
        kind("const", false, { _, p -> ps(p, 0) }, sa(null))
        kind("default", false, { t, p -> if (MigrateCore.isBlank(t)) ps(p, 0) else t }, sa(null))
        kind("blank", false, { t, _ -> if (MigrateCore.isBlank(t)) "" else t })
        kind("upper", false, { t, _ -> MigrateCore.asciiUpper(t) })
        kind("lower", false, { t, _ -> MigrateCore.asciiLower(t) })
        kind("substr", false, { t, p -> MigrateValue.substr(t, pi(p, 0), pi(p, 1)) }, ia(1, MAX_LEN.toLong()), ia(0, MAX_LEN.toLong()))
        kind("split", false, { t, p -> MigrateValue.splitPart(t, ps(p, 0), pi(p, 1)) }, na(null), ia(1, MAX_LEN.toLong()))
        kind(
            "pad", false, { t, p -> MigrateValue.pad(t, pi(p, 0), ps(p, 1), if (ps(p, 2) == "L") 0 else 1) },
            ia(0, MAX_LEN.toLong()), sa("0"), ea("L", "L", "R"),
        )
        kind("replace", false, { t, p -> t.replace(ps(p, 0), ps(p, 1)) }, na(null), sa(null))
        kind(
            "digits", false,
            { t, _ ->
                val f = MigrateCore.foldWidth(t)
                val sb = StringBuilder()
                for (c in f) {
                    if (c in '0'..'9') sb.append(c)
                }
                sb.toString()
            },
        )
        kind(
            "fit", false,
            { t, p -> MigrateValue.fitText(t, pi(p, 0), UNITS.indexOf(ps(p, 1)), listOf("cut", "error").indexOf(ps(p, 2))) },
            ia(1, MAX_LEN.toLong()), ea("chars", "chars", "cp932", "utf8"), ea("cut", "cut", "error"),
        )
        kind("bool", true, { t, p -> if (MigrateCore.parseBool(t)!!) ps(p, 0) else ps(p, 1) }, sa("true"), sa("false"))
        kind("number", true, { t, p -> MigrateValue.parseNumber(t, pi(p, 0)) }, ia(0, 2, 0))
        kind("scale", true, { t, p -> MigrateValue.setScale(t, pi(p, 0), pi(p, 1)) }, ia(0, 18), ia(0, 3, 1))
        kind("decimal", true, { t, p -> MigrateValue.fitDecimal(t, pi(p, 0), pi(p, 1), pi(p, 2)) }, ia(1, 38), ia(0, 38), ia(0, 3, 1))
        kind(
            "int", true, { t, p -> MigrateValue.fitInt(t, ps(p, 0).toInt(), ps(p, 1) == "1") },
            ea("64", "8", "16", "32", "64"), ea("1", "0", "1"),
        )
        kind("date", true, { t, _ -> parseDate(t).toString() })
        kind("wareki", true, { t, _ -> MigrateCore.lib { Wareki.parse(strip(t)) }.toString() })
        kind("date_format", true, { t, p -> DateText.formatDate(parseDate(t), ps(p, 0)) }, na(null))
        kind("year_month", true, { t, _ -> DateText.parseYearMonth(strip(t)) })
        kind(
            "wareki_format", true,
            { t, p ->
                val d = parseDate(t)
                val st = Wareki.Style.values()[pi(p, 0)]
                MigrateCore.lib { Wareki.format(d, st) }
            },
            ia(0, 3, 0),
        )
        kind("hankaku", false, { t, p -> MigrateCore.lib { Kana.toHankaku(t, pi(p, 0)) } }, ia(0, 15, 15))
        kind("zenkaku", false, { t, p -> MigrateCore.lib { Kana.toZenkaku(t, pi(p, 0)) } }, ia(0, 15, 15))
        kind("hira2kata", false, { t, _ -> MigrateCore.lib { Kana.hiraganaToKatakana(t) } })
        kind("kata2hira", false, { t, _ -> MigrateCore.lib { Kana.katakanaToHiragana(t) } })
        kind("nayose_text", false, { t, p -> MigrateCore.lib { Nayose.normalizeText(t, pi(p, 0)) } }, ia(0, 255, 63))
        kind(
            "nayose_company", false, { t, p -> MigrateCore.lib { Nayose.normalizeCompany(t, pi(p, 0), pi(p, 1)) } },
            ia(0, 255, 63), ia(0, 2, 0),
        )
        kind("nayose_person", false, { t, p -> MigrateCore.lib { Nayose.normalizePerson(t, pi(p, 0)) } }, ia(0, 255, 63))
        kind("nayose_kana", false, { t, p -> MigrateCore.lib { Nayose.normalizeKana(t, pi(p, 0)) } }, ia(0, 255, 63))
        kind("nayose_address", false, { t, p -> MigrateCore.lib { Nayose.normalizeAddress(t, pi(p, 0)) } }, ia(0, 255, 63))
        kind("kanji", false, { t, _ -> MigrateCore.lib { Nayose.standardKanji(t) } })
        kind("phone", true, { t, _ -> MigrateCore.lib { PhoneNumbers.formatPhone(strip(t)) } })
        kind("postal", true, { t, _ -> MigrateCore.lib { PhoneNumbers.formatPostalCode(strip(t)) } })
        kind("cp932_safe", false, { t, _ -> MigrateCore.lib { Cp932.toCp932Safe(t) } })
        kind("code_normalize", false, { t, _ -> MigrateCore.lib { CheckDigits.normalize(t)!! } })
        kind("concat", false, null, sa("")) // 複数の元の列をつなぐ（apply だけ）
    }

    /** 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは INVALID。 */
    private fun normParams(kind: String, params: List<String>): Array<Any?> {
        val k = KINDS[kind] ?: throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
        val spec = k.spec
        if (params.size > spec.size) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
        val out = arrayOfNulls<Any?>(spec.size)
        for (i in spec.indices) {
            val sp = spec[i]
            if (i < params.size) {
                val p = params[i]
                if (sp.type == 'I') {
                    if (!isDig(p) || p.length > 9) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    val v = p.toInt()
                    if (v < sp.lo || v > sp.hi) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    out[i] = v
                } else if (sp.type == 'E') {
                    if (!sp.cands!!.contains(p)) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    out[i] = p
                } else {
                    if (p.isEmpty() && sp.type == 'N') throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    out[i] = p
                }
            } else {
                if (sp.type == 'I') {
                    if (!sp.hasIdef) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    out[i] = sp.idef.toInt()
                } else {
                    if (sp.sdef == null) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
                    out[i] = sp.sdef
                }
            }
        }
        if (kind == "decimal" && pi(out, 1) > pi(out, 0)) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM)
        return out
    }

    private fun convertValue(text: String, kind: String, params: List<String>): String {
        val p = normParams(kind, params)
        val k = KINDS[kind]!!
        val fn = k.fn ?: throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CONCAT_NEEDS_TABLE)
        if (k.readsNumber && MigrateCore.isBlank(text)) return ""
        MigrateCore.surrogateFree(text)
        return fn(text, p)
    }

    // ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
    private class Rule(val name: String, val srcs: List<Int>, val kind: String, val params: Array<Any?>)

    private fun prepDefs(defs: List<List<String>>, ncols: Int): List<Rule> {
        if (defs.size > MAX_COLS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_RULES)
        if (defs.isEmpty()) throw HikariKitError.invalid("defs:0", "不正な値です", MigrateErrorCodes.EMPTY_DEFS)
        val rules = ArrayList<Rule>()
        var i = 0
        for (r in defs) {
            i++
            val w = "defs:$i"
            if (r.size < 3) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW)
            val name = r[0]
            val src = r[1]
            val kind = r[2]
            if (!KINDS.containsKey(kind)) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW)
            val srcs = ArrayList<Int>()
            if (src == "0") {
                if (kind != "const") throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW)
            } else {
                val parts = MigrateCore.splitStr(src, "+")
                if (parts.size > 1 && kind != "concat") throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW)
                for (p in parts) {
                    if (!isDig(p) || p.length > 4 || p[0] == '0' || p.toInt() > MAX_COLS) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE)
                    if (ncols > 0 && p.toInt() > ncols) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE)
                    srcs.add(p.toInt())
                }
                if (parts.size > MAX_LEN) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE)
            }
            if (kind == "const" && src != "0" && srcs.size != 1) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW)
            val params: Array<Any?>
            try {
                params = normParams(kind, r.subList(3, r.size))
            } catch (e: HikariKitError) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateCore.errorCodeOf(e)) // 引数の誤りの番号を引き継ぐ
            }
            rules.add(Rule(name, srcs, kind, params))
        }
        return rules
    }

    private fun applyRule(row: List<String>, rule: Rule): String {
        if (rule.kind == "concat") {
            for (c in rule.srcs) MigrateCore.surrogateFree(cell(row, c))
            val sb = StringBuilder()
            val sep = rule.params[0] as String
            for (j in rule.srcs.indices) {
                if (j > 0) sb.append(sep)
                sb.append(cell(row, rule.srcs[j]))
            }
            return sb.toString()
        }
        val text = if (rule.srcs.isEmpty()) "" else cell(row, rule.srcs[0])
        val spec = KINDS[rule.kind]!!
        if (spec.readsNumber && MigrateCore.isBlank(text)) return ""
        MigrateCore.surrogateFree(text)
        return spec.fn!!(text, rule.params)
    }

    private fun convertTable(
        table: List<List<String>>,
        rules: List<Rule>,
        header: Boolean,
        onError: Int,
        errs: MutableList<List<String>>?,
    ): List<List<String>> {
        MigrateCore.checkTable(table)
        val out = ArrayList<List<String>>()
        if (header && table.isNotEmpty()) {
            val h = ArrayList<String>()
            for (r in rules) h.add(r.name)
            out.add(h)
        }
        for (ri in 1..table.size) {
            if (header && ri == 1) continue
            val row = table[ri - 1]
            val nw = ArrayList<String>()
            var k = 0
            for (rule in rules) {
                k++
                val e = MigrateCore.own { nw.add(applyRule(row, rule)) }
                if (e != null) {
                    if (errs != null) {
                        val src = if (rule.srcs.isEmpty()) "" else cell(row, rule.srcs[0])
                        errs.add(listOf(ri.toString(), k.toString(), rule.name, MigrateCore.codeOf(e), src))
                    }
                    if (errs == null && onError == 0) throw MigrateCore.at(e, "$ri:$k")
                    if (onError == 2 && rule.srcs.isNotEmpty()) {
                        nw.add(cell(row, rule.srcs[0]))
                    } else {
                        nw.add("")
                    }
                }
            }
            out.add(nw)
        }
        return out
    }

    private fun convOpts(options: String): IntArray {
        val o = MigrateCore.parseOpts(options, "header", "on_error")
        return intArrayOf(MigrateCore.optInt(o, "header", 0, 1, 0), MigrateCore.optInt(o, "on_error", 0, 2, 0))
    }

    /** 値を 1 つ、名前で選んだ変換にかける。 */
    @JvmStatic
    fun value(text: String, kind: String, params: List<String>): String = try {
        valueImpl(text, kind, params)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_VALUE, arrayOf<Any?>(text, kind, params))
    }

    private fun valueImpl(text: String, kind: String, params: List<String>): String = convertValue(text, kind, params)

    /** 変換の種類の一覧（名前順）。 */
    @JvmStatic
    fun kinds(): List<String> = ArrayList(KINDS.keys)

    /** 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。 */
    @JvmStatic
    fun apply(table: List<List<String>>, defs: List<List<String>>, options: String): List<List<String>> {
        try {
            return applyImpl(table, defs, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_APPLY, arrayOf<Any?>(table, defs, options))
        }
    }

    private fun applyImpl(table: List<List<String>>, defs: List<List<String>>, options: String): List<List<String>> {
        val o = convOpts(options)
        val rules = prepDefs(defs, MigrateCore.width(table))
        return convertTable(table, rules, o[0] == 1, o[1], null)
    }

    /** 変換の定義の誤りを調べる。規則の数を返す。 */
    @JvmStatic
    fun checkDefs(defs: List<List<String>>, ncols: Int): Int {
        try {
            return checkDefsImpl(defs, ncols)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_CHECK_DEFS, arrayOf<Any?>(defs, ncols))
        }
    }

    private fun checkDefsImpl(defs: List<List<String>>, ncols: Int): Int {
        if (ncols < 0) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT)
        return prepDefs(defs, ncols).size
    }

    /** 変換で誤りになったセルの一覧（行|規則番号|名前|エラー|元の値。移行の報告書の材料）。 */
    @JvmStatic
    fun errors(table: List<List<String>>, defs: List<List<String>>, options: String): List<List<String>> {
        try {
            return errorsImpl(table, defs, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_ERRORS, arrayOf<Any?>(table, defs, options))
        }
    }

    private fun errorsImpl(table: List<List<String>>, defs: List<List<String>>, options: String): List<List<String>> {
        val o = convOpts(options)
        val rules = prepDefs(defs, MigrateCore.width(table))
        val errs = ArrayList<List<String>>()
        convertTable(table, rules, o[0] == 1, 1, errs)
        return errs
    }

    /** 表の 1 列だけを変換する。 */
    @JvmStatic
    fun applyColumn(table: List<List<String>>, col: Int, kind: String, params: List<String>, options: String): List<List<String>> {
        try {
            return applyColumnImpl(table, col, kind, params, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_APPLY_COLUMN, arrayOf<Any?>(table, col, kind, params, options))
        }
    }

    private fun applyColumnImpl(table: List<List<String>>, col: Int, kind: String, params: List<String>, options: String): List<List<String>> {
        val o = convOpts(options)
        val header = o[0] == 1
        MigrateCore.needCol(col)
        normParams(kind, params)
        if (KINDS[kind]!!.fn == null) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CONCAT_NEEDS_TABLE)
        MigrateCore.checkTable(table)
        val out = ArrayList<List<String>>()
        for (ri in 1..table.size) {
            val row = ArrayList(table[ri - 1])
            if (!(header && ri == 1)) {
                val text = cell(row, col)
                var v = ""
                val e = MigrateCore.own { v = convertValue(text, kind, params) }
                if (e != null) {
                    if (o[1] == 0) throw MigrateCore.at(e, "$ri:$col")
                    v = if (o[1] == 2) text else ""
                }
                while (row.size < col) row.add("")
                row[col - 1] = v
            }
            out.add(row)
        }
        return out
    }

    // ---- 桁あふれ・文字数あふれの検出
    private class Limit(val col: Int, val kind: String, val a: IntArray)

    private fun limitArgs(k: String): Int {
        if (LEN_KINDS.contains(k)) return 1
        if (NUM_KINDS.contains(k)) return 2
        return -1
    }

    private fun prepLimits(limits: List<List<String>>): List<Limit> {
        if (limits.size > MAX_COLS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_RULES)
        val out = ArrayList<Limit>()
        var i = 0
        for (r in limits) {
            i++
            val w = "limits:$i"
            if (r.size < 3 || !isDig(r[0]) || r[0].length > 4 || r[0][0] == '0' || r[0].toInt() > MAX_COLS) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            }
            val k = r[1]
            val na = limitArgs(k)
            if (na < 0 || r.size != 2 + na) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            for (j in 2 until r.size) {
                if (!isDig(r[j]) || r[j].length > 9) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            }
            val a = IntArray(na) { j -> r[2 + j].toInt() }
            if (na == 1 && !(a[0] >= 1 && a[0] <= MAX_LEN)) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            if (k == "decimal" && !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0])) throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            if (k == "int" && !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1))) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW)
            }
            out.add(Limit(r[0].toInt(), k, a))
        }
        return out
    }

    /** 桁あふれ・文字数あふれのセルを探す（行|列|種類|実際|上限）。 */
    @JvmStatic
    fun findOverflow(table: List<List<String>>, limits: List<List<String>>, options: String): List<List<String>> {
        try {
            return findOverflowImpl(table, limits, options)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_FIND_OVERFLOW, arrayOf<Any?>(table, limits, options))
        }
    }

    private fun findOverflowImpl(table: List<List<String>>, limits: List<List<String>>, options: String): List<List<String>> {
        val o = MigrateCore.parseOpts(options, "header")
        val header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1
        val lim = prepLimits(limits)
        MigrateCore.checkTable(table)
        val out = ArrayList<List<String>>()
        for (ri in 1..table.size) {
            if (header && ri == 1) continue
            val row = table[ri - 1]
            for (l in lim) {
                val t = cell(row, l.col)
                val k = l.kind
                val num = NUM_KINDS.contains(k)
                if (num && MigrateCore.isBlank(t)) continue
                if (!num && t.isEmpty()) continue
                if (!num) {
                    val unit = UNITS.indexOf(k)
                    var n = 0
                    val e = MigrateCore.own { n = MigrateCore.textLength(t, unit) }
                    if (e != null) {
                        out.add(listOf(ri.toString(), l.col.toString(), k, "-", l.a[0].toString()))
                        continue
                    }
                    if (n > l.a[0]) out.add(listOf(ri.toString(), l.col.toString(), k, n.toString(), l.a[0].toString()))
                } else if (k == "decimal") {
                    val e = MigrateCore.own { MigrateValue.fitDecimal(t, l.a[0], l.a[1], 0) } // 小数点以下は切り捨てて入るか
                    if (e != null) {
                        out.add(listOf(ri.toString(), l.col.toString(), k, t, "${l.a[0]},${l.a[1]}"))
                    }
                } else {
                    val e = MigrateCore.own { MigrateValue.fitInt(t, l.a[0], l.a[1] == 1) }
                    if (e != null) {
                        out.add(listOf(ri.toString(), l.col.toString(), k, t, (if (l.a[1] == 1) "s" else "u") + l.a[0]))
                    }
                }
            }
        }
        return out
    }
}
