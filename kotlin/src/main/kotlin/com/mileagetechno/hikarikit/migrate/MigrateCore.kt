package com.mileagetechno.hikarikit.migrate

import com.mileagetechno.hikarikit.bizcore.ErrorKind
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Num
import com.mileagetechno.hikarikit.bizcore.Spec
import com.mileagetechno.hikarikit.bizcore.Table
import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.text.Cp932
import java.math.BigInteger

/**
 * 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のオブジェクト。公開 API ではない）。
 * 数のゆれの読み取り・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
 * 浮動小数点は使わない。エラーは [HikariKitError]（日付の部品の例外 [HikariKitDateException] はそのまま通す）。
 */
object MigrateCore {
    /** 表の行数の上限 */
    const val MAX_ROWS: Int = 2000000

    /** 列番号・定義の規則の数の上限 */
    const val MAX_COLS: Int = 1000

    /** 長さ・幅・桁位置の引数の上限 */
    const val MAX_LEN: Int = 1000000

    /** 小数の桁数の合計の上限 */
    const val MAX_DIGITS: Int = 38

    /** 合計の小数点以下の桁数の上限 */
    const val MAX_SCALE_SUM: Int = 9

    /** 64 ビット符号つき整数の最大（合計の答えの範囲） */
    @JvmField
    val I63: BigInteger = BigInteger.valueOf(Long.MAX_VALUE)

    /** 一覧の要素数の上限 */
    const val MAX_LIST: Int = 1000000

    private val TEN: BigInteger = BigInteger.TEN

    // ---------------------------------------------------------------- エラー

    /** エラーの種類。このモジュールの例外と日付の部品の例外だけ。ほかは null。 */
    @JvmStatic
    fun kindOf(e: Throwable): ErrorKind? {
        if (e is HikariKitError) return e.kind
        if (e is HikariKitDateException) return ErrorKind.valueOf(e.kind.name)
        return null
    }

    /** エラー番号。このモジュールの例外と日付の部品の例外のものを返す（ほかは null）。 */
    @JvmStatic
    fun errorCodeOf(e: Throwable): String? {
        if (e is HikariKitError) return e.errorCode
        if (e is HikariKitDateException) return e.errorCode
        return null
    }

    /** エラーを実行役の書き方（`!INVALID@場所` など）にする。 */
    @JvmStatic
    fun codeOf(e: RuntimeException): String {
        if (e is HikariKitError) return e.code()
        return "!" + kindOf(e)!!.name
    }

    /**
     * 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
     * RANGE は場所を付けない。PARSE（欄の中身が読めない）は INVALID@場所（場所を付けるのは INVALID だけ）。
     */
    @JvmStatic
    fun at(e: RuntimeException, where: String): HikariKitError {
        var k = kindOf(e) ?: throw e // このモジュールの例外でも日付の例外でもない（そのまま通す）
        var code = errorCodeOf(e)
        if (k == ErrorKind.RANGE) return HikariKitError(ErrorKind.RANGE, "", null, code)
        if (k == ErrorKind.PARSE) {
            // 種類が INVALID に変わるので、元の番号（PARSE の番号）は引き継げない（番号の種類は 1 つ）
            k = ErrorKind.INVALID
            code = MigrateErrorCodes.CELL_UNREADABLE
        }
        return HikariKitError(k, "", where, code)
    }

    /**
     * body を実行して、このモジュールの例外か日付の部品の例外が出たらそれを返す（出なければ null）。
     * それ以外の例外は受けずに、そのまま外へ出す。
     */
    inline fun own(body: () -> Unit): RuntimeException? {
        try {
            body()
        } catch (e: HikariKitError) {
            return e
        } catch (e: HikariKitDateException) {
            return e
        }
        return null
    }

    /** 既存のモジュールの関数を呼ぶ。そのモジュールの例外は INVALID にする（日付・このモジュールの例外はそのまま）。 */
    @JvmStatic
    fun <T> lib(c: () -> T): T {
        try {
            return c()
        } catch (e: HikariKitError) {
            throw e
        } catch (e: HikariKitDateException) {
            throw e
        } catch (e: IllegalArgumentException) {
            throw HikariKitError.invalid(null, "不正な値です", libErrorCode(e)) // そのモジュールの番号をそのまま引き継ぐ
        }
    }

    /** 既存のモジュールの例外が持つエラー番号（`errorCode`。無ければ null）。モジュールごとに例外の型が違うので、メソッド名で引く。 */
    private fun libErrorCode(e: IllegalArgumentException): String? =
        try {
            e.javaClass.getMethod("getErrorCode").invoke(e) as? String
        } catch (ex: ReflectiveOperationException) {
            null
        }

    // ---------------------------------------------------------------- 文字列

    /** 空白として扱う文字（前後を取る・空の判定）: 半角空白・タブ・CR・LF・全角空白。 */
    @JvmStatic
    fun isWs(c: Char): Boolean = c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　'

    /** 前後の空白（[isWs]）を取る。 */
    @JvmStatic
    fun strip(s: String): String {
        var a = 0
        var b = s.length
        while (a < b && isWs(s[a])) a++
        while (b > a && isWs(s[b - 1])) b--
        return s.substring(a, b)
    }

    /** 全角の英数字・記号を半角に（U+FF01〜U+FF5E・U+3000）。 */
    @JvmStatic
    fun foldWidth(s: String): String = Table.fullwidthAsciiToHalf(s)

    /** 英大文字だけを小文字に。 */
    @JvmStatic
    fun asciiLower(s: String): String {
        var sb: StringBuilder? = null
        for (i in 0 until s.length) {
            val c = s[i]
            if (c in 'A'..'Z') {
                if (sb == null) sb = StringBuilder(s)
                sb.setCharAt(i, (c.code + 32).toChar())
            }
        }
        return if (sb == null) s else sb.toString()
    }

    /** 英小文字だけを大文字に。 */
    @JvmStatic
    fun asciiUpper(s: String): String {
        var sb: StringBuilder? = null
        for (i in 0 until s.length) {
            val c = s[i]
            if (c in 'a'..'z') {
                if (sb == null) sb = StringBuilder(s)
                sb.setCharAt(i, (c.code - 32).toChar())
            }
        }
        return if (sb == null) s else sb.toString()
    }

    /** ASCII の数字だけで 1 文字以上か。 */
    @JvmStatic
    fun isDig(s: String): Boolean {
        if (s.isEmpty()) return false
        for (c in s) {
            if (c < '0' || c > '9') return false
        }
        return true
    }

    /** コードポイントの数。 */
    @JvmStatic
    fun cpLen(s: String): Int = s.codePointCount(0, s.length)

    /** 文字列の比較（Unicode のコードポイント順。Python の文字列の比較と同じ）。 */
    @JvmStatic
    fun cmp(a: String, b: String): Int {
        var i = 0
        var j = 0
        while (i < a.length && j < b.length) {
            val x = a.codePointAt(i)
            val y = b.codePointAt(j)
            if (x != y) return if (x < y) -1 else 1
            i += Character.charCount(x)
            j += Character.charCount(y)
        }
        val ea = i >= a.length
        val eb = j >= b.length
        return if (ea == eb) 0 else if (ea) -1 else 1
    }

    /** 文字列の並びの比較（辞書順。要素はコードポイント順。Python のタプルの比較と同じ）。 */
    @JvmStatic
    fun cmpList(a: List<String>, b: List<String>): Int {
        val n = minOf(a.size, b.size)
        for (i in 0 until n) {
            val c = cmp(a[i], b[i])
            if (c != 0) return c
        }
        return a.size.compareTo(b.size)
    }

    /** コードポイント順の比較器。 */
    @JvmField
    val CP_ORDER: Comparator<String> = Comparator { a, b -> cmp(a, b) }

    /** 区切り文字列（空でない）で分ける（Python の str.split(delim) と同じ。正規表現は使わない）。 */
    @JvmStatic
    fun splitStr(s: String, delim: String): MutableList<String> {
        val out = ArrayList<String>()
        var start = 0
        while (true) {
            val k = s.indexOf(delim, start)
            if (k < 0) {
                out.add(s.substring(start))
                return out
            }
            out.add(s.substring(start, k))
            start = k + delim.length
        }
    }

    /** 対になっていない（片方だけの）サロゲートがあれば INVALID。 */
    @JvmStatic
    fun surrogateFree(s: String) {
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (Character.isHighSurrogate(c)) {
                if (i + 1 < s.length && Character.isLowSurrogate(s[i + 1])) {
                    i++
                } else {
                    throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.SURROGATE_CHAR)
                }
            } else if (Character.isLowSurrogate(c)) {
                throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.SURROGATE_CHAR)
            }
            i++
        }
    }

    // ---------------------------------------------------------------- spec（オプション）

    /** `名前=値;…`（bizcore の spec と同じ決まり）。 */
    @JvmStatic
    fun parseOpts(spec: String?, vararg allowed: String): Map<String, String> = Spec.parse(spec, allowed.toList(), emptyList())

    /** 必須の名前つき。 */
    @JvmStatic
    fun parseOptsReq(spec: String?, allowed: Array<String>, vararg required: String): Map<String, String> =
        Spec.parse(spec, allowed.toList(), required.toList())

    /** spec の整数（`-?[0-9]+`・18 桁まで）。無ければ dflt。形・範囲の誤りは INVALID@名前。 */
    @JvmStatic
    fun optInt(o: Map<String, String>, name: String, lo: Long, hi: Long, dflt: Long): Int =
        Spec.specInt(o, name, lo, hi, dflt).toInt()

    /** `1,3,5` の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは INVALID@名前。 */
    @JvmStatic
    fun optCols(o: Map<String, String>, name: String, maxn: Int): List<Int>? {
        if (!o.containsKey(name)) return null
        return parseCols(o[name]!!, name, maxn)
    }

    /** 列番号の並び。 */
    @JvmStatic
    fun parseCols(v: String, where: String, maxn: Int): List<Int> {
        val parts = splitStr(v, ",")
        if (parts.size > maxn) throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST)
        val out = ArrayList<Int>()
        for (p in parts) {
            if (!isDig(p) || p.length > 4 || p[0] == '0') throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST)
            val n = p.toInt()
            if (n < 1 || n > MAX_COLS || out.contains(n)) throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST)
            out.add(n)
        }
        return out
    }

    // ---------------------------------------------------------------- 表

    /** 行番号つきの行。[idx] は 1 始まりの行番号・[cells] は行のセル。 */
    class IRow internal constructor(val idx: Int, val cells: List<String>)

    /** 表の行数が上限を超えたら RANGE。 */
    @JvmStatic
    fun checkTable(t: List<List<String>>) {
        if (t.size > MAX_ROWS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_ROWS)
    }

    /** 1 始まりの列番号のセル。行が短ければ空。 */
    @JvmStatic
    fun cell(row: List<String>, c: Int): String = if (c <= row.size) row[c - 1] else ""

    /** 表の最大の幅。 */
    @JvmStatic
    fun width(t: List<List<String>>): Int {
        var w = 0
        for (r in t) {
            if (r.size > w) w = r.size
        }
        return w
    }

    /** 列番号の検査（1 未満は INVALID・1000 超は RANGE）。 */
    @JvmStatic
    fun needCol(c: Int): Int {
        if (c < 1) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_COLUMN_NUMBER)
        if (c > MAX_COLS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.COLUMN_TOO_LARGE)
        return c
    }

    /** 見出しを除いたデータ行（行番号つき）。 */
    @JvmStatic
    fun dataRows(table: List<List<String>>, header: Boolean): List<IRow> {
        checkTable(table)
        val out = ArrayList<IRow>()
        for (i in 1..table.size) {
            if (header && i == 1) continue
            out.add(IRow(i, table[i - 1]))
        }
        return out
    }

    /**
     * 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）。
     */
    @JvmStatic
    fun foldKey(s0: String, flags: Int): String {
        var s = s0
        if ((flags and 2) != 0) s = foldWidth(s)
        if ((flags and 1) != 0) s = strip(s)
        if ((flags and 4) != 0) s = asciiLower(s)
        return s
    }

    // ---------------------------------------------------------------- 10 進数（整数 × 10^-scale）

    /** 小数（10^scale 倍の整数 [v] と小数点以下の桁数 [s]）。 */
    class Dec(@JvmField val v: BigInteger, @JvmField val s: Int)

    /**
     * 数のゆれを読んで [Dec] にする。受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）:
     * `1234 1,234（3 桁区切りだけ）12.50 +5 -5 −5 △5 ▲5 (1,234) ¥1,234 1,234円 5-（末尾のマイナス）-¥5`。
     * 負の印は 1 つだけ。読めないと PARSE、桁が 38 を超えると RANGE。
     * mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば INVALID）・2 小数点以下の末尾の 0 を落とす。
     */
    @JvmStatic
    fun readNumber(text: String, mode: Int): Dec {
        var s = foldWidth(text)
        s = s.replace('−', '-').replace('￥', '¥')
        s = strip(s)
        var neg = 0
        if (s.length >= 2 && s[0] == '(' && s[s.length - 1] == ')') {
            neg++
            s = strip(s.substring(1, s.length - 1))
        }
        if (s.isNotEmpty() && (s[0] == '△' || s[0] == '▲')) {
            neg++
            s = strip(s.substring(1))
        }
        if (s.isNotEmpty() && (s[0] == '+' || s[0] == '-')) {
            if (s[0] == '-') neg++
            s = strip(s.substring(1))
        }
        if (s.isNotEmpty() && s[0] == '¥') {
            s = strip(s.substring(1))
            if (s.isNotEmpty() && (s[0] == '+' || s[0] == '-')) {
                if (s[0] == '-') neg++
                s = strip(s.substring(1))
            }
        }
        if (s.endsWith("円")) s = strip(s.substring(0, s.length - 1))
        if (s.endsWith("-")) {
            neg++
            s = strip(s.substring(0, s.length - 1))
        }
        if (neg > 1 || s.isEmpty()) throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE)
        var ip: String
        var fp: String
        val dot = s.indexOf('.')
        if (dot >= 0) {
            ip = s.substring(0, dot)
            fp = s.substring(dot + 1)
            if (!isDig(fp)) throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE)
        } else {
            ip = s
            fp = ""
        }
        if (ip.indexOf(',') >= 0) {
            val g = splitStr(ip, ",")
            var ok = g[0].length in 1..3
            var i = 1
            while (i < g.size && ok) {
                ok = g[i].length == 3
                i++
            }
            i = 0
            while (i < g.size && ok) {
                ok = isDig(g[i])
                i++
            }
            if (!ok) throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE)
            val sb = StringBuilder()
            for (x in g) sb.append(x)
            ip = sb.toString()
        }
        if (!isDig(ip)) throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE)
        var z = 0
        while (z < ip.length && ip[z] == '0') z++
        ip = if (z == ip.length) "0" else ip.substring(z)
        if (mode == 2) {
            var e = fp.length
            while (e > 0 && fp[e - 1] == '0') e--
            fp = fp.substring(0, e)
        } else if (mode == 1) {
            for (c in fp) {
                if (c != '0') throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.NOT_WHOLE_NUMBER)
            }
            fp = ""
        }
        val digits = (if (ip == "0") 0 else ip.length) + fp.length // 整数部が 0 だけなら 0 桁と数える
        if (digits > MAX_DIGITS) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.NUMBER_TOO_LONG)
        val v = BigInteger(ip + fp)
        return Dec(if (neg > 0 && v.signum() != 0) v.negate() else v, fp.length)
    }

    /** 10^scale 倍の整数を小数の文字列にする。 */
    @JvmStatic
    fun fmtDec(v: BigInteger, scale: Int): String {
        val a = v.abs().toString()
        val sb = StringBuilder()
        for (i in a.length until scale + 1) sb.append('0')
        sb.append(a)
        val s = sb.toString()
        val body = if (scale == 0) s else s.substring(0, s.length - scale) + "." + s.substring(s.length - scale)
        return if (v.signum() < 0) "-$body" else body
    }

    /** 桁数を s から newScale にそろえる（増やすときは 0 を足し、減らすときは端数処理 mode）。 */
    @JvmStatic
    fun rescale(v: BigInteger, s: Int, newScale: Int, mode: Int): BigInteger {
        if (newScale >= s) return v.multiply(TEN.pow(newScale - s))
        return Num.roundDiv(v, TEN.pow(s - newScale), mode)
    }

    /** 絶対値の 10 進の桁数。 */
    @JvmStatic
    fun ndigits(v: BigInteger): Int = v.abs().toString().length

    /** 2 つの小数の比較（-1・0・1）。 */
    @JvmStatic
    fun decCmp(a: Dec, b: Dec): Int = decCmp(a.v, a.s, b.v, b.s)

    /** 2 つの小数の比較（-1・0・1）。 */
    @JvmStatic
    fun decCmp(va: BigInteger, sa: Int, vb: BigInteger, sb: Int): Int {
        val s = maxOf(sa, sb)
        val x = va.multiply(TEN.pow(s - sa))
        val y = vb.multiply(TEN.pow(s - sb))
        return x.compareTo(y)
    }

    // ---------------------------------------------------------------- 空・真偽のゆれ

    private val BLANK_TOKENS: Set<String> = hashSetOf("", "null", "nil", "n/a", "-", "--", "\\n")
    private val TRUE_TOKENS: Set<String> = hashSetOf(
        "1", "y", "yes", "true", "t", "on",
        "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真",
    )
    private val FALSE_TOKENS: Set<String> = hashSetOf(
        "0", "n", "no", "false", "f", "off",
        "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽",
    )

    private fun tok(s: String): String = asciiLower(strip(foldWidth(s)))

    /** 空のゆれ（空・NULL・-・n/a など）か。 */
    @JvmStatic
    fun isBlank(text: String): Boolean = BLANK_TOKENS.contains(tok(text))

    /** 真偽のゆれを読む。空のゆれなら null。読めなければ INVALID。 */
    @JvmStatic
    fun parseBool(text: String): Boolean? {
        val t = tok(text)
        if (BLANK_TOKENS.contains(t)) return null
        if (TRUE_TOKENS.contains(t)) return true
        if (FALSE_TOKENS.contains(t)) return false
        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_BOOL)
    }

    // ---------------------------------------------------------------- 長さ・文字

    /** 1 文字の長さ。unit 0 文字数・1 CP932 のバイト数（表せなければ INVALID）・2 UTF-8 のバイト数。 */
    @JvmStatic
    fun charLen(cp: Int, unit: Int): Int {
        if (unit == 0) return 1
        if (unit == 2) return if (cp < 0x80) 1 else if (cp < 0x800) 2 else if (cp < 0x10000) 3 else 4
        if (!Cp932.isCp932Char(cp)) throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CHAR_NOT_CP932)
        return if (cp <= 0x7F || (cp in 0xFF61..0xFF9F)) 1 else 2
    }

    /** 文字列の長さ（unit は [charLen]）。 */
    @JvmStatic
    fun textLength(s: String, unit: Int): Int {
        var n = 0
        var i = 0
        while (i < s.length) {
            val cp = s.codePointAt(i)
            i += Character.charCount(cp)
            n += charLen(cp, unit)
        }
        return n
    }

    /**
     * 小数の合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると RANGE。
     * check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき RANGE（答えだけを確かめる）。
     * check でない（等しいかを調べるだけの）ときは大きさを見ない。
     */
    @JvmStatic
    fun sumScaled(vals: List<Dec>, check: Boolean): Dec {
        var sc = 0
        for (d in vals) {
            if (d.s > sc) sc = d.s
        }
        if (sc > MAX_SCALE_SUM) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SCALE_TOO_LARGE)
        var total = BigInteger.ZERO
        for (d in vals) total = total.add(d.v.multiply(TEN.pow(sc - d.s)))
        if (check && total.abs().compareTo(I63) > 0) throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SUM_OUT_OF_RANGE)
        return Dec(total, sc)
    }
}
