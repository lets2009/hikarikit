package com.mileagetechno.hikarikit.validate

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.ErrorKind
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.datestext.DateText
import com.mileagetechno.hikarikit.migrate.MigrateCore
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS
import com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN
import com.mileagetechno.hikarikit.migrate.MigrateCore.isDig
import com.mileagetechno.hikarikit.migrate.MigrateCore.strip
import com.mileagetechno.hikarikit.number.CheckDigits
import com.mileagetechno.hikarikit.number.PhoneNumbers
import java.util.TreeMap

/** 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（関数 id `validate.rule.*`）。 */
object RuleCheck {
    /** 理由の番号と日本語。 */
    internal val REASONS: MutableMap<Int, String> = TreeMap()

    private fun reason(k: Int, v: String) {
        REASONS[k] = v
    }

    /** 理由の日本語（無ければ空）。 */
    internal fun reasonOf(code: Int): String = REASONS[code] ?: ""

    /** 検査の引数の種類。 */
    internal enum class P { INT, SN, DEC, DATE, MASK, LIST }

    /** 検査の種類（規則）の定義。dflt の Long.MIN_VALUE は既定なし。 */
    internal class Def(
        val spec: Array<out P>,
        val lo: LongArray,
        val hi: LongArray,
        val dflt: LongArray,
        val reason: Int,
        val fn: ((String, Array<Any?>) -> Boolean)?,
    )

    private val RULES: MutableMap<String, Def> = TreeMap()
    private const val NONE: Long = Long.MIN_VALUE

    private fun rule(name: String, reason: Int, fn: ((String, Array<Any?>) -> Boolean)?, vararg spec: P) {
        val n = spec.size
        val d = LongArray(n) { NONE }
        RULES[name] = Def(spec, LongArray(n), LongArray(n), d, reason, fn)
    }

    /** 整数の引数の範囲・既定を設定する。 */
    private fun ints(name: String, idx: Int, lo: Long, hi: Long, dflt: Long) {
        val d = RULES[name]!!
        d.lo[idx] = lo
        d.hi[idx] = hi
        d.dflt[idx] = dflt
    }

    private fun pi(p: Array<Any?>, k: Int): Int = p[k] as Int

    private fun ps(p: Array<Any?>, k: Int): String = p[k] as String

    private fun lenOf(v: String, unit: Int): Int? {
        try {
            return MigrateCore.textLength(v, unit)
        } catch (e: HikariKitError) {
            return null
        }
    }

    /** 日付を ISO の文字列にする（読めなければ null）。 */
    internal fun dateIso(v: String): String? {
        try {
            return DateText.parseDate(strip(v)).toString()
        } catch (e: HikariKitDateException) {
            return null
        }
    }

    private fun boolOk(v: String): Boolean {
        try {
            return MigrateCore.parseBool(v) != null
        } catch (e: HikariKitError) {
            return false
        }
    }

    /** 数の比較（読めなければ null）。 */
    private fun numCmp(v: String, bound: Dec): Int? {
        try {
            return MigrateCore.decCmp(MigrateCore.readNumber(v, 0), bound)
        } catch (e: HikariKitError) {
            return null
        }
    }

    init {
        reason(101, "必須項目が空です")
        reason(111, "整数ではありません")
        reason(112, "小数の形（桁数・小数点以下の桁数）が違います")
        reason(113, "日付として読めません")
        reason(114, "時刻として読めません")
        reason(115, "年月として読めません")
        reason(116, "真偽の値として読めません")
        reason(117, "郵便番号の形ではありません")
        reason(118, "電話番号として読めません")
        reason(119, "メールアドレスの形ではありません")
        reason(120, "使えない文字が含まれています")
        reason(121, "CP932 で表せない文字が含まれています")
        reason(131, "個人番号として正しくありません")
        reason(132, "法人番号として正しくありません")
        reason(133, "適格請求書発行事業者の登録番号として正しくありません")
        reason(134, "GTIN（JAN）として正しくありません")
        reason(135, "検査数字（Luhn）が合いません")
        reason(141, "長すぎます")
        reason(142, "短すぎます")
        reason(143, "長さが決まりと違います")
        reason(151, "最小値より小さいです")
        reason(152, "最大値より大きいです")
        reason(153, "日付が早すぎます")
        reason(154, "日付が遅すぎます")
        reason(161, "形式（マスク）に合いません")
        reason(162, "先頭が決まりと違います")
        reason(163, "末尾が決まりと違います")
        reason(171, "選べる値にありません")
        reason(172, "使えない値です")
        reason(181, "前の列が後の列より大きいです")
        reason(182, "前の列が後の列以上です")
        reason(183, "2 つの列が同じではありません")
        reason(184, "2 つの列が同じです")
        reason(185, "値を比べられません")
        reason(186, "合計が各列の和と合いません")
        reason(187, "合計が積と合いません")
        reason(188, "条件の列が決まった値のとき、必須の列が空です")
        reason(189, "どの列も空です（どれか 1 つは必要）")
        reason(191, "参照先にありません")
        reason(201, "合計が明細の和と合いません")
        reason(202, "明細に対応する合計がありません")
        reason(203, "金額として読めません")

        rule("required", 101, null)
        rule("int", 111, { v, _ -> ValueCheck.isInteger(v) })
        rule("decimal", 112, { v, p -> ValueCheck.isDecimal(v, pi(p, 0), pi(p, 1)) }, P.INT, P.INT)
        ints("decimal", 0, 1, 38, NONE)
        ints("decimal", 1, 0, 38, NONE)
        rule("date", 113, { v, p -> ValueCheck.isDate(v, pi(p, 0)) }, P.INT)
        ints("date", 0, 0, 2, 0)
        rule("time", 114, { v, p -> ValueCheck.isTime(v, pi(p, 0)) }, P.INT)
        ints("time", 0, 0, 2, 0)
        rule("yearmonth", 115, { v, _ -> ValueCheck.isYearMonth(v) })
        rule("bool", 116, { v, _ -> boolOk(v) })
        rule("postal", 117, { v, p -> ValueCheck.isPostal(v, pi(p, 0)) }, P.INT)
        ints("postal", 0, 0, 1, 0)
        rule("phone", 118, { v, _ -> PhoneNumbers.isValidPhone(v) })
        rule("email", 119, { v, p -> ValueCheck.isEmail(v, pi(p, 0)) }, P.INT)
        ints("email", 0, 0, 1, 0)
        rule("charset", 120, { v, p -> ValueCheck.isCharset(v, pi(p, 0)) }, P.INT)
        ints("charset", 0, 1, 2047, NONE)
        rule("cp932", 121, { v, _ -> lenOf(v, 1) != null })
        rule("mynumber", 131, { v, _ -> CheckDigits.isValidMyNumber(v) })
        rule("corpno", 132, { v, _ -> CheckDigits.isValidCorporateNumber(v) })
        rule("invoice", 133, { v, _ -> CheckDigits.isValidInvoiceNumber(v) })
        rule("gtin", 134, { v, _ -> CheckDigits.isValidGtin(v) })
        rule("luhn", 135, { v, _ -> CheckDigits.isValidLuhn(v) })
        rule(
            "maxlen", 141,
            { v, p ->
                val n = lenOf(v, pi(p, 1))
                n != null && n <= pi(p, 0)
            },
            P.INT, P.INT,
        )
        ints("maxlen", 0, 0, MAX_LEN.toLong(), NONE)
        ints("maxlen", 1, 0, 2, 0)
        rule(
            "minlen", 142,
            { v, p ->
                val n = lenOf(v, pi(p, 1))
                n != null && n >= pi(p, 0)
            },
            P.INT, P.INT,
        )
        ints("minlen", 0, 0, MAX_LEN.toLong(), NONE)
        ints("minlen", 1, 0, 2, 0)
        rule(
            "len", 143,
            { v, p ->
                val n = lenOf(v, pi(p, 1))
                n != null && n == pi(p, 0)
            },
            P.INT, P.INT,
        )
        ints("len", 0, 0, MAX_LEN.toLong(), NONE)
        ints("len", 1, 0, 2, 0)
        rule(
            "min", 151,
            { v, p ->
                val c = numCmp(v, p[0] as Dec)
                c != null && c >= 0
            },
            P.DEC,
        )
        rule(
            "max", 152,
            { v, p ->
                val c = numCmp(v, p[0] as Dec)
                c != null && c <= 0
            },
            P.DEC,
        )
        rule(
            "datemin", 153,
            { v, p ->
                val d = dateIso(v)
                d != null && MigrateCore.cmp(d, ps(p, 0)) >= 0
            },
            P.DATE,
        )
        rule(
            "datemax", 154,
            { v, p ->
                val d = dateIso(v)
                d != null && MigrateCore.cmp(d, ps(p, 0)) <= 0
            },
            P.DATE,
        )
        rule("mask", 161, { v, p -> ValueCheck.matchesMask(v, ps(p, 0)) }, P.MASK)
        rule("prefix", 162, { v, p -> v.startsWith(ps(p, 0)) }, P.SN)
        rule("suffix", 163, { v, p -> v.endsWith(ps(p, 0)) }, P.SN)
        rule("in", 171, { v, p -> p.any { x -> v == x } }, P.LIST)
        rule("notin", 172, { v, p -> p.none { x -> v == x } }, P.LIST)
    }

    /** 検査の種類の理由の番号。 */
    internal fun reasonOfKind(kind: String): Int = RULES[kind]!!.reason

    /** 規則の引数の並びを検査して型つきの並びにする。誤りは INVALID（bound の読み取りの誤りはその種類）。 */
    internal fun normRuleParams(kind: String, params: List<String>): Array<Any?> {
        val d = RULES[kind] ?: throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.UNKNOWN_RULE)
        val spec = d.spec
        if (spec.size == 1 && spec[0] == P.LIST) {
            if (params.isEmpty()) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
            return Array<Any?>(params.size) { params[it] }
        }
        if (params.size > spec.size) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
        val out = arrayOfNulls<Any?>(spec.size)
        for (i in spec.indices) {
            if (i >= params.size) {
                if (spec[i] == P.INT && d.dflt[i] != NONE) {
                    out[i] = d.dflt[i].toInt()
                    continue
                }
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
            }
            val p = params[i]
            when (spec[i]) {
                P.DEC -> out[i] = MigrateCore.readNumber(p, 0)
                P.DATE -> {
                    if (ValueCheck.dateParts(p, "-") == null) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
                    out[i] = p
                }
                P.MASK -> {
                    ValueCheck.maskParse(p)
                    if (p.isEmpty()) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK)
                    out[i] = p
                }
                P.INT -> {
                    if (!isDig(p) || p.length > 9) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
                    val v = p.toInt()
                    if (v < d.lo[i] || v > d.hi[i]) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
                    out[i] = v
                }
                else -> {
                    if (p.isEmpty()) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
                    out[i] = p
                }
            }
        }
        if (kind == "decimal" && pi(out, 1) > pi(out, 0)) throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM)
        return out
    }

    /** 値を検査の種類 1 つで調べる（required 以外）。 */
    internal fun runRule(kind: String, v: String, p: Array<Any?>): Boolean = RULES[kind]!!.fn!!(v, p)

    /**
     * 規則の本体を守りつきで流す。本体は読めない値を false で返す作りなので、例外は今は出ない。
     * 将来の規則が例外を投げても、その値を「不合格」として検査を続ける（手本の Python と同じ守り）。
     * 到達しない守りなので網羅率から外す（build/verify/coverage_exclusions_kotlin.txt）。
     */
    @com.mileagetechno.hikarikit.bizcore.UnreachableGenerated
    internal fun runRuleSafe(kind: String, v: String, p: Array<Any?>): Boolean =
        try {
            runRule(kind, v, p)
        } catch (e: HikariKitError) {
            false
        } catch (e: HikariKitDateException) {
            false
        }

    /** 列ごとの規則の使い方。 */
    internal class Use(val kind: String, val params: Array<Any?>)

    /** 検査の定義の表（列|種類|引数…）を、列ごとの規則にする。 */
    internal fun prepRules(rules: List<List<String>>): Map<Int, List<Use>> {
        if (rules.size > 10000) throw HikariKitError.range("範囲の外です", ValidateErrorCodes.TOO_MANY_RULES)
        val cols = TreeMap<Int, MutableList<Use>>()
        var i = 0
        for (r in rules) {
            i++
            val w = "rules:$i"
            if (r.size < 2 || !isDig(r[0]) || r[0].length > 4 || r[0][0] == '0' || r[0].toInt() > MAX_COLS) {
                throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW)
            }
            val p: Array<Any?>
            try {
                p = normRuleParams(r[1], r.subList(2, r.size))
            } catch (e: HikariKitError) {
                // INVALID の誤りは番号を引き継ぐ。RANGE・PARSE（数の読み取り）は種類が変わるので、この行の番号にする
                throw HikariKitError.invalid(w, "不正な値です", if (e.kind == ErrorKind.INVALID) e.errorCode else ValidateErrorCodes.BAD_RULE_ROW)
            }
            cols.getOrPut(r[0].toInt()) { ArrayList() }.add(Use(r[1], p))
        }
        return cols
    }

    /** 理由の番号と日本語の一覧。 */
    @JvmStatic
    fun reasons(): List<List<String>> {
        val out = ArrayList<List<String>>()
        for ((k, v) in REASONS) out.add(arrayListOf(k.toString(), v))
        return out
    }

    /** 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。 */
    @JvmStatic
    fun checkValue(text: String, kind: String, params: List<String>): Int {
        try {
            return checkValueImpl(text, kind, params)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_RULE_CHECK_VALUE, arrayOf<Any?>(text, kind, params))
        }
    }

    private fun checkValueImpl(text: String, kind: String, params: List<String>): Int {
        val p = normRuleParams(kind, params)
        if (kind == "required") return if (strip(text).isEmpty()) 101 else 0
        if (strip(text).isEmpty()) return 0
        val ok = runRuleSafe(kind, text, p)
        return if (ok) 0 else RULES[kind]!!.reason
    }

    /** 検査の定義の誤りを調べる。規則の数を返す。 */
    @JvmStatic
    fun checkRules(rules: List<List<String>>): Int {
        try {
            return checkRulesImpl(rules)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_RULE_CHECK_RULES, arrayOf<Any?>(rules))
        }
    }

    private fun checkRulesImpl(rules: List<List<String>>): Int {
        prepRules(rules)
        return rules.size
    }
}
