package com.mileagetechno.hikarikit.datestext

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.date.DateErrorCodes
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalc.DateCore.EraRow
import com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MAX_ORD
import com.mileagetechno.hikarikit.datescalc.DateCore.WAREKI_MIN_ORD
import com.mileagetechno.hikarikit.datescalc.DateCore.dateOf
import com.mileagetechno.hikarikit.datescalc.DateCore.dim
import com.mileagetechno.hikarikit.datescalc.DateCore.fromOrd
import com.mileagetechno.hikarikit.datescalc.DateCore.invalid
import com.mileagetechno.hikarikit.datescalc.DateCore.isDig
import com.mileagetechno.hikarikit.datescalc.DateCore.isoWd
import com.mileagetechno.hikarikit.datescalc.DateCore.ordOf
import com.mileagetechno.hikarikit.datescalc.DateCore.parseError
import com.mileagetechno.hikarikit.datescalc.DateCore.rangeError
import com.mileagetechno.hikarikit.datescalc.DateCore.toOrdL
import com.mileagetechno.hikarikit.datescalc.DateCore.zpad
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes
import java.time.LocalDate

/**
 * 日付の読み書き：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする
 * （関数 id `dates.text.*`）。
 *
 * 読み取りの誤りは、読めない形が PARSE、形は読めるが存在しない日・元号の期間外・曜日の食い違いが INVALID、
 * 範囲の外（西暦 1〜9999 年・和暦 1873〜2099 年）が RANGE。仕様は 説明書_日付の拡充モジュール.md。
 * 全角の英数・記号（U+FF01〜U+FF5E）だけ半角にし、Unicode の正規化（NFKC）は使わない。
 */
object DateText {
    /** format_range の書式: 2026年4月1日〜2027年3月31日 */
    const val RANGE_SEIREKI = 0

    /** format_range の書式: 2026年4月1日〜30日（同じ年・月を省く） */
    const val RANGE_SEIREKI_SHORT = 1

    /** format_range の書式: 令和8年4月1日〜令和9年3月31日 */
    const val RANGE_WAREKI = 2

    /** format_range の書式: 令和の年・月を省く形 */
    const val RANGE_WAREKI_SHORT = 3

    /** format_year_month の書式: 2026年12月 */
    const val YM_SEIREKI = 0

    /** format_year_month の書式: 令和8年12月 */
    const val YM_WAREKI = 1

    /** format_year_month の書式: R8.12 */
    const val YM_ABBR = 2

    /** format_year_month の書式: R08.12 */
    const val YM_ABBR_ZERO = 3

    private const val WS = " \t\r\n　"
    private const val KPOS = "〇一二三四五六七八九"
    private const val KALL = KPOS + "十百千"
    private const val KONE = "一二三四五六七八九"
    private const val VALUE_CAP = 1000000000000L

    // ---------------------------------------------------------------- 読み取りの部品
    /** 全角の記号・英数（U+FF01〜U+FF5E）を半角にする。 */
    private fun norm(text: String): String {
        val sb = StringBuilder(text.length)
        for (ch in text) {
            var c = ch
            if (c.code in 0xFF01..0xFF5E) c = (c.code - 0xFEE0).toChar()
            sb.append(c)
        }
        return sb.toString()
    }

    private fun isWs(c: Char): Boolean = WS.indexOf(c) >= 0

    private fun stripWs(s: String): String {
        var i = 0
        var j = s.length
        while (i < j && isWs(s[i])) i++
        while (j > i && isWs(s[j - 1])) j--
        return s.substring(i, j)
    }

    private fun asciiLower(c: Char): Char = if (c in 'A'..'Z') (c.code + 32).toChar() else c

    private fun eqIgnoreAsciiCase(a: String, b: String): Boolean {
        if (a.length != b.length) return false
        for (i in a.indices) if (asciiLower(a[i]) != asciiLower(b[i])) return false
        return true
    }

    /** 曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0 */
    private fun weekdayToken(tok: String): Int {
        if (tok.length == 1 && DateCore.WD_KANJI.indexOf(tok[0]) >= 0) return DateCore.WD_KANJI.indexOf(tok[0]) + 1
        if (tok.length == 3 && DateCore.WD_KANJI.indexOf(tok[0]) >= 0 && tok.substring(1) == "曜日") {
            return DateCore.WD_KANJI.indexOf(tok[0]) + 1
        }
        for (i in 0 until 7) {
            if (eqIgnoreAsciiCase(tok, DateCore.WD_EN3[i]) || eqIgnoreAsciiCase(tok, DateCore.WD_EN[i])) return i + 1
        }
        return 0
    }

    private fun isDigit(c: Char): Boolean = c in '0'..'9'

    /** 語と語の間の空白（半角・全角・複数・タブ）を取り除く。数字の途中（`20 26`）に空白があれば PARSE。 */
    private fun squeezeWs(s0: String): String {
        val s = stripWs(s0) // 前後の空白は捨てる。これで空白は必ず前後に文字のある途中にだけある
        val out = StringBuilder()
        for (i in s.indices) {
            val c = s[i]
            if (isWs(c)) {
                val a = s[i - 1]
                var j = i + 1
                while (isWs(s[j])) j++
                val aNum = isDigit(a) || KALL.indexOf(a) >= 0
                val bNum = isDigit(s[j]) || KALL.indexOf(s[j]) >= 0
                if (aNum && bNum) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
                continue
            }
            out.append(c)
        }
        return out.toString()
    }

    /** 末尾の曜日を取り除いた結果（残り・ISO の曜日。無ければ 0）。 */
    private class WdSplit(val rest: String, val wd: Int)

    /**
     * 末尾の曜日を取り除く。決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、
     * かっこなしの `月曜日` だけ。日付と曜日の間の空白は可。大文字小文字は区別しない（英語）。
     */
    private fun stripWeekday(s: String): WdSplit {
        if (s.endsWith(")")) {
            val i = s.lastIndexOf('(')
            if (i >= 0) {
                val w = weekdayToken(s.substring(i + 1, s.length - 1))
                if (w != 0) return WdSplit(stripWs(s.substring(0, i)), w)
            }
        }
        if (s.length >= 3 && s.endsWith("曜日") && DateCore.WD_KANJI.indexOf(s[s.length - 3]) >= 0) {
            return WdSplit(stripWs(s.substring(0, s.length - 3)), DateCore.WD_KANJI.indexOf(s[s.length - 3]) + 1)
        }
        return WdSplit(s, 0)
    }

    /** 読んだ数。kind 'a' 半角（digits = 桁数）・'k' 漢数字（place false: 〇 の並べ書き、true: 位取り）。 */
    private class Num(val kind: Char, val value: Long, val digits: Int, val place: Boolean, val hasSen: Boolean, val next: Int)

    private fun kanjiValue(tok: String): Num? {
        if (tok.all { KPOS.indexOf(it) >= 0 }) {
            var v = 0L
            for (c in tok) v = minOf(v * 10 + KPOS.indexOf(c), VALUE_CAP)
            return Num('k', v, tok.length, false, false, 0)
        }
        var pos = 0
        var total = 0L
        var hasSen = false
        val units = arrayOf("千", "百", "十")
        val mults = intArrayOf(1000, 100, 10)
        for (u in 0 until 3) {
            if (pos + 1 < tok.length && KONE.indexOf(tok[pos]) >= 0 && tok.substring(pos + 1, pos + 2) == units[u]) {
                total += KPOS.indexOf(tok[pos]) * mults[u]
                pos += 2
                hasSen = hasSen || u == 0
            } else if (pos < tok.length && tok.substring(pos, pos + 1) == units[u]) {
                total += mults[u]
                pos += 1
                hasSen = hasSen || u == 0
            }
        }
        if (pos < tok.length && KONE.indexOf(tok[pos]) >= 0) {
            total += KPOS.indexOf(tok[pos])
            pos++
        }
        if (pos != tok.length) return null
        return Num('k', total, 0, true, hasSen, 0)
    }

    /** 数を読む。数でなければ null。漢数字の文法違反は PARSE。 */
    private fun readNum(s: String, i: Int): Num? {
        if (i >= s.length) return null
        val c = s[i]
        if (isDigit(c)) {
            var j = i
            while (j < s.length && isDigit(s[j])) j++
            return Num('a', DateCore.digVal(s.substring(i, j)).toLong(), j - i, false, false, j)
        }
        if (KALL.indexOf(c) >= 0) {
            var j = i
            while (j < s.length && KALL.indexOf(s[j]) >= 0) j++
            val r = kanjiValue(s.substring(i, j)) ?: throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
            return Num(r.kind, r.value, r.digits, r.place, r.hasSen, j)
        }
        return null
    }

    /** 元号の書き出しの結果（元号 or null・読んだ長さ）。 */
    private class EraPrefix(val era: EraRow?, val len: Int)

    private fun readEraPrefix(s: String): EraPrefix {
        for (e in DateCore.ERAS) if (s.startsWith(e.name)) return EraPrefix(e, 2)
        for (e in DateCore.ERAS) if (s.startsWith(e.one)) return EraPrefix(e, 1)
        // s は空でない（呼び出し側が空を先にはねている）
        val c = s[0]
        if (c in 'A'..'Z' || c in 'a'..'z') {
            val up = c.uppercaseChar().toString()
            for (e in DateCore.ERAS) if (up == e.abbr) return EraPrefix(e, 1)
        }
        return EraPrefix(null, 0)
    }

    /** 西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り（2 桁・3 桁の年はあいまい → PARSE） */
    private fun gregYearOk(t: Num): Boolean {
        if (t.kind == 'a') return t.digits == 4
        return (!t.place && t.digits == 4) || (t.place && t.hasSen)
    }

    /** 日付・年月の書き方を読んだ結果（意味の検査はまだ）。 */
    private class Scan(val era: EraRow?, val yv: Long, val mv: Int, val dv: Int)

    private fun scan(s: String, withDay: Boolean): Scan {
        if (withDay && s.length == 8 && isDig(s)) {
            return Scan(null, s.substring(0, 4).toLong(), s.substring(4, 6).toInt(), s.substring(6).toInt())
        }
        if (!withDay && s.length == 6 && isDig(s)) {
            return Scan(null, s.substring(0, 4).toLong(), s.substring(4).toInt(), 0)
        }
        val ep = readEraPrefix(s)
        val era = ep.era
        var i = ep.len
        var gan = false
        val ykind: Char
        val yv: Long
        if (era != null) {
            if (s.startsWith("元", i)) {
                gan = true
                yv = 1
                ykind = 'g'
                i += 1
            } else {
                val t = readNum(s, i) ?: throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
                if (t.kind == 'a' && t.digits > 3) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
                ykind = t.kind
                yv = t.value
                i = t.next
            }
        } else {
            val t = readNum(s, i)
            if (t == null || !gregYearOk(t)) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
            ykind = t.kind
            yv = t.value
            i = t.next
        }
        if (i >= s.length) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        val sep = s[i]
        val marker: Boolean
        if (sep == '年') {
            marker = true
        } else if ((sep == '.' || sep == '/' || sep == '-') && !gan && ykind == 'a') {
            marker = false // 記号の区切りは半角の数だけ
        } else {
            throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        }
        i++
        var t = readNum(s, i)
        if (t == null || (t.kind == 'a' && t.digits > 2) || (!marker && t.kind != 'a')) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        val mv = minOf(t.value, Int.MAX_VALUE.toLong()).toInt()
        i = t.next
        var dv = 0
        if (marker) {
            if (!s.startsWith("月", i)) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
            i++
            if (withDay) {
                t = readNum(s, i)
                if (t == null || (t.kind == 'a' && t.digits > 2)) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
                dv = minOf(t.value, Int.MAX_VALUE.toLong()).toInt()
                i = t.next
                if (!s.startsWith("日", i)) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
                i++
            }
        } else if (withDay) {
            if (!s.startsWith(sep.toString(), i)) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
            t = readNum(s, i + 1)
            if (t == null || t.kind != 'a' || t.digits > 2) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
            dv = t.value.toInt()
            i = t.next
        }
        if (i != s.length) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        return Scan(era, yv, mv, dv)
    }

    private fun resolveDate(era: EraRow?, yv: Long, m: Int, d: Int): Int {
        if (era == null) {
            if (m < 1 || m > 12 || d < 1 || d > dim(yv, m)) throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE)
            if (yv < 1 || yv > 9999) throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE)
            return toOrdL(yv, m, d).toInt()
        }
        if (yv < 1) throw invalid("和暦の年は 1 以上です", DateErrorCodes.BAD_ERA_YEAR)
        val gy = fromOrd(era.first)[0] + yv - 1
        if (m < 1 || m > 12 || d < 1 || d > dim(gy, m)) throw invalid("存在しない日付です", ComErrorCodes.NO_SUCH_DATE)
        val n = toOrdL(gy, m, d)
        if (n < WAREKI_MIN_ORD) throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        if (n < era.first || (era.hasLast() && n > era.last)) throw invalid("その元号の期間にない日です", DateErrorCodes.OUTSIDE_ERA)
        if (n > WAREKI_MAX_ORD) throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        return n.toInt()
    }

    private fun parseDateOrd(text: String): Int {
        val sp = stripWeekday(stripWs(norm(text)))
        var s = sp.rest
        if (s.isEmpty()) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        s = squeezeWs(s)
        val sc = scan(s, true)
        val n = resolveDate(sc.era, sc.yv, sc.mv, sc.dv)
        if (sp.wd != 0 && isoWd(n) != sp.wd) throw invalid("曜日が日付と合いません", DatesTextErrorCodes.WEEKDAY_MISMATCH) // 曜日が日付と合わない
        return n
    }

    private fun fmtEraYear(ey: Int, gan: Boolean): String = if (gan && ey == 1) "元" else ey.toString()

    private val TOKENS = arrayOf(
        "yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee", "m", "d", "g", "e", "E",
    )

    private fun formatDateOrd(n: Int, pattern: String): String {
        val v = fromOrd(n)
        val y = v[0]
        val m = v[1]
        val d = v[2]
        val wd = isoWd(n) - 1
        val out = StringBuilder()
        var i = 0
        while (i < pattern.length) {
            val c = pattern[i]
            if (c == '"') {
                val j = pattern.indexOf('"', i + 1)
                if (j < 0) throw invalid("引用符が閉じていません", DatesTextErrorCodes.UNCLOSED_QUOTE) // 決め: 閉じていない引用符は INVALID
                out.append(pattern, i + 1, j)
                i = j + 1
                continue
            }
            var tok: String? = null
            for (t in TOKENS) {
                if (pattern.startsWith(t, i)) {
                    tok = t
                    break
                }
            }
            if (tok == null) {
                out.append(c)
                i++
                continue
            }
            i += tok.length
            when (tok) {
                "yyyy" -> out.append(zpad(y.toLong(), 4))
                "yy" -> out.append(zpad((y % 100).toLong(), 2))
                "m" -> out.append(m)
                "mm" -> out.append(zpad(m.toLong(), 2))
                "d" -> out.append(d)
                "dd" -> out.append(zpad(d.toLong(), 2))
                "dddd" -> out.append(DateCore.WD_EN[wd])
                "ddd" -> out.append(DateCore.WD_EN3[wd])
                "aaaa" -> out.append(DateCore.WD_KANJI[wd]).append("曜日")
                "aaa" -> out.append(DateCore.WD_KANJI[wd])
                else -> {
                    val e = DateCore.eraOfOrd(n)
                    val ey = DateCore.eraYear(n, e)
                    when (tok) {
                        "ggg" -> out.append(e.name)
                        "gg" -> out.append(e.one)
                        "g" -> out.append(e.abbr)
                        "e" -> out.append(ey)
                        "ee" -> out.append(zpad(ey.toLong(), 2))
                        else -> out.append(fmtEraYear(ey, true))
                    }
                }
            }
        }
        return out.toString()
    }

    private fun formatRangeOrd(a: Int, b: Int, style: Int): String {
        if (style < 0 || style > 3) throw invalid("書式の番号が不正です", ComErrorCodes.BAD_ENUM)
        if (a > b) throw invalid("終了日が開始日より前です", DatesCalcErrorCodes.END_BEFORE_START)
        if (style == 0 || style == 1) {
            val av = fromOrd(a)
            val bv = fromOrd(b)
            val left = "${av[0]}年${av[1]}月${av[2]}日"
            if (style == 1 && a == b) return left // 同じ日なら日付 1 つだけ
            val right = if (style == 0 || av[0] != bv[0]) {
                "${bv[0]}年${bv[1]}月${bv[2]}日"
            } else if (av[1] != bv[1]) {
                "${bv[1]}月${bv[2]}日"
            } else {
                "${bv[2]}日"
            }
            return "${left}〜${right}"
        }
        val ea = DateCore.eraOfOrd(a)
        val eya = DateCore.eraYear(a, ea)
        val eb = DateCore.eraOfOrd(b)
        val eyb = DateCore.eraYear(b, eb)
        val av = fromOrd(a)
        val bv = fromOrd(b)
        val left = "${ea.name}${fmtEraYear(eya, true)}年${av[1]}月${av[2]}日"
        if (style == 3 && a == b) return left
        val right = if (style == 2 || ea !== eb || eya != eyb) {
            "${eb.name}${fmtEraYear(eyb, true)}年${bv[1]}月${bv[2]}日"
        } else if (av[1] != bv[1]) {
            "${bv[1]}月${bv[2]}日"
        } else {
            "${bv[2]}日"
        }
        return "${left}〜${right}"
    }

    private fun parseYearMonthText(text: String): String {
        var s = squeezeWs(stripWs(norm(text)))
        if (s.length > 1 && (s[s.length - 1] == '分' || s[s.length - 1] == '度')) {
            s = s.substring(0, s.length - 1) // 決め: 「分」「度」はどの書き方の後ろにもつけてよい
        }
        if (s.isEmpty()) throw parseError("読み取れません", DatesTextErrorCodes.UNREADABLE)
        val sc = scan(s, false)
        val m = sc.mv
        val yv = sc.yv
        if (m < 1 || m > 12) throw invalid("月は 1〜12 です", DatesCalcErrorCodes.BAD_MONTH)
        val era = sc.era
        if (era == null) {
            if (yv < 1 || yv > 9999) throw rangeError("年は 1〜9999 です", DateErrorCodes.YEAR_OUT_OF_RANGE)
            return DateCore.fmtYm(yv.toInt(), m)
        }
        if (yv < 1) throw invalid("和暦の年は 1 以上です", DateErrorCodes.BAD_ERA_YEAR)
        val gy = fromOrd(era.first)[0] + yv - 1
        val first = toOrdL(gy, m, 1)
        val last = toOrdL(gy, m, dim(gy, m))
        if (last < WAREKI_MIN_ORD) throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        if (last < era.first || (era.hasLast() && first > era.last)) {
            throw invalid("その元号の期間にない月です", DateErrorCodes.OUTSIDE_ERA) // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
        }
        if (first > WAREKI_MAX_ORD) throw rangeError("和暦は 1873-01-01〜2099-12-31 だけです", DateErrorCodes.WAREKI_OUT_OF_RANGE)
        return DateCore.fmtYm(gy.toInt(), m)
    }

    private fun formatYearMonthText(ym: String, style: Int): String {
        val v = DateCore.parseYm(ym)
        val y = v[0]
        val m = v[1]
        if (style == 0) return "${y}年${m}月"
        if (style < 1 || style > 3) throw invalid("書式の番号が不正です", ComErrorCodes.BAD_ENUM)
        val last = toOrdL(y.toLong(), m, dim(y, m)).toInt() // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
        val e = DateCore.eraOfOrd(last)
        val ey = DateCore.eraYear(last, e)
        if (style == 1) return "${e.name}${fmtEraYear(ey, true)}年${m}月"
        if (style == 2) return "${e.abbr}$ey.$m"
        return "${e.abbr}${zpad(ey.toLong(), 2)}.${zpad(m.toLong(), 2)}"
    }

    // ---------------------------------------------------------------- 公開 API
    /** 西暦・和暦・漢数字・曜日つきの日付を読んで [LocalDate] にする。 */
    @JvmStatic
    fun parseDate(text: String): LocalDate = try {
        parseDateImpl(text)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_PARSE_DATE, arrayOf<Any?>(text))
    }

    private fun parseDateImpl(text: String): LocalDate = dateOf(parseDateOrd(text).toLong())

    /** Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。 */
    @JvmStatic
    fun formatDate(date: LocalDate, pattern: String): String = try {
        formatDateImpl(date, pattern)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_DATE, arrayOf<Any?>(date, pattern))
    }

    private fun formatDateImpl(date: LocalDate, pattern: String): String = formatDateOrd(ordOf(date), pattern)

    /** 期間を文字にする。from が後なら INVALID。 */
    @JvmStatic
    @JvmOverloads
    fun formatRange(from: LocalDate, to: LocalDate, style: Int = RANGE_SEIREKI): String {
        try {
            return formatRangeImpl(from, to, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_RANGE, arrayOf<Any?>(from, to, style))
        }
    }

    private fun formatRangeImpl(from: LocalDate, to: LocalDate, style: Int): String {
        val a = ordOf(from)
        val b = ordOf(to)
        return formatRangeOrd(a, b, style)
    }

    /** 年月を読んで `YYYY-MM` にする。 */
    @JvmStatic
    fun parseYearMonth(text: String): String = try {
        parseYearMonthImpl(text)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_PARSE_YEAR_MONTH, arrayOf<Any?>(text))
    }

    private fun parseYearMonthImpl(text: String): String = parseYearMonthText(text)

    /** `YYYY-MM` を文字にする（元号をまたぐ月は月末の日の元号）。 */
    @JvmStatic
    @JvmOverloads
    fun formatYearMonth(ym: String, style: Int = YM_SEIREKI): String = try {
        formatYearMonthImpl(ym, style)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, DatesTextErrorCodes.LOOK_TEXT_FORMAT_YEAR_MONTH, arrayOf<Any?>(ym, style))
    }

    private fun formatYearMonthImpl(ym: String, style: Int): String = formatYearMonthText(ym, style)
}
