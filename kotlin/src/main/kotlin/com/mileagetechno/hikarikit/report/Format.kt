package com.mileagetechno.hikarikit.report

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled
import com.mileagetechno.hikarikit.bizcore.Spec

/** 表示の整え（report.format.*）。表示幅は半角（ASCII と半角カナ）が 1・それ以外は 2。制御文字は幅を決められない。 */
object Format {
    private val BLANK_KNOWN: List<String> = listOf("cols", "mode", "starts")
    private const val FW_DIGIT = "０１２３４５６７８９"

    private fun cpWidth(o: Int): Int {
        if (o < 0x20 || o == 0x7F) {
            throw HikariKitError.invalidMsg("制御文字は幅を決められません", ReportErrorCodes.CONTROL_CHAR)
        }
        if (o <= 0x7E || (o in 0xFF61..0xFF9F)) { // 0x20 未満と 0x7F は上で除いてある
            return 1
        }
        return 2
    }

    private fun width(s: String): Int {
        var w = 0
        var i = 0
        while (i < s.length) {
            val cp = s.codePointAt(i)
            w += cpWidth(cp)
            i += Character.charCount(cp)
        }
        return w
    }

    private fun needRange(v: Int, lo: Int, hi: Int): Int = needRange(v, lo, hi, ComErrorCodes.BAD_ENUM)

    private fun needRange(v: Int, lo: Int, hi: Int, code: String): Int {
        if (v < lo || v > hi) {
            throw HikariKitError.invalidMsg("範囲の外です", code)
        }
        return v
    }

    private fun rep(s: String, n: Int): String {
        val sb = StringBuilder()
        for (i in 0 until n) {
            sb.append(s)
        }
        return sb.toString()
    }

    /** 同じ値が続く所を空欄にする。spec: cols（対象の列）・mode（0 は上の列まで全部同じなら、1 は列ごと）・starts（空欄にしない行番号）。 */
    @JvmStatic
    fun blankRepeats(table: List<List<String>>, spec: String): List<List<String>> {
        try {
            return blankRepeatsImpl(table, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_BLANK_REPEATS, arrayOf<Any?>(table, spec))
        }
    }

    private fun blankRepeatsImpl(table: List<List<String>>, spec: String): List<List<String>> {
        val rows = Scaled.needRows(table)
        val sp = Spec.parse(spec, BLANK_KNOWN, Util.NONE)
        val cols = Util.cols(if (sp.containsKey("cols")) sp["cols"]!! else "", "cols")
        val mode = Spec.specInt(sp, "mode", 0L, 1L, 0L)
        val st = Util.cols(if (sp.containsKey("starts")) sp["starts"]!! else "", "starts")
        val w = Util.rect(rows)
        for (c in cols) {
            if (c > w) {
                throw HikariKitError.invalidMsg("列番号が列数を超えています", ReportErrorCodes.COLUMN_OUT_OF_TABLE)
            }
        }
        val starts = HashSet<Int>(st)
        val out = ArrayList<List<String>>()
        for (i in rows.indices) {
            val r = rows[i]
            val row = ArrayList<String>(r)
            if (i > 0 && !starts.contains(i + 1)) {
                val prev = rows[i - 1]
                var same = true
                for (c in cols) {
                    val eq = r[c - 1] == prev[c - 1]
                    if (mode == 0L) {
                        same = same && eq
                        if (same) {
                            row[c - 1] = ""
                        }
                    } else if (eq) {
                        row[c - 1] = ""
                    }
                }
            }
            out.add(row)
        }
        return out
    }

    /** 表示幅（半角 ASCII・半角カナは 1、それ以外は 2。制御文字は INVALID）。 */
    @JvmStatic
    fun displayWidth(text: String): Int = try {
        displayWidthImpl(text)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_DISPLAY_WIDTH, arrayOf<Any?>(text))
    }

    private fun displayWidthImpl(text: String): Int = width(text)

    /** 幅 width に整える。align は 0 左・1 右・2 中央、overflow は 0 なら RANGE・1 なら切り詰める。 */
    @JvmStatic
    fun fit(text0: String, width: Int, align: Int, overflow: Int): String {
        try {
            return fitImpl(text0, width, align, overflow)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_FIT, arrayOf<Any?>(text0, width, align, overflow))
        }
    }

    private fun fitImpl(text0: String, width: Int, align: Int, overflow: Int): String {
        var text = text0
        val w = needRange(width, 0, 1000, ReportErrorCodes.BAD_WIDTH)
        val al = needRange(align, 0, 2)
        val ov = needRange(overflow, 0, 1)
        var tw = width(text)
        if (tw > w) {
            if (ov == 0) {
                throw HikariKitError.range("幅に入りません", ReportErrorCodes.TEXT_TOO_WIDE)
            }
            val cut = StringBuilder()
            var acc = 0
            var i = 0
            while (true) { // 全体の幅が w より大きいので、途中で必ず break する
                val cp = text.codePointAt(i)
                val cw = cpWidth(cp)
                if (acc + cw > w) {
                    break
                }
                cut.appendCodePoint(cp)
                acc += cw
                i += Character.charCount(cp)
            }
            text = cut.toString()
            tw = acc
        }
        val extra = w - tw
        if (al == 0) {
            return text + rep(" ", extra)
        }
        if (al == 1) {
            return rep(" ", extra) + text
        }
        val left = extra / 2
        return rep(" ", left) + text + rep(" ", extra - left)
    }

    /**
     * 金額の書き方。negStyle は 0 マイナス・1 ▲・2 △・3 括弧・4 後ろのマイナス。comma は 3 桁区切り、fullwidth は全角。
     * width が 0 でなければ右寄せ（幅に入らなければ RANGE）。
     */
    @JvmStatic
    fun amount(value: String, width: Int, negStyle: Int, comma: Boolean, fullwidth: Boolean): String {
        try {
            return amountImpl(value, width, negStyle, comma, fullwidth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_FORMAT_AMOUNT, arrayOf<Any?>(value, width, negStyle, comma, fullwidth))
        }
    }

    private fun amountImpl(value: String, width: Int, negStyle: Int, comma: Boolean, fullwidth: Boolean): String {
        val d = Scaled.parseDec(value)
        val w = needRange(width, 0, 1000, ReportErrorCodes.BAD_WIDTH)
        val ns = needRange(negStyle, 0, 4)
        val neg = d.m.signum() < 0
        val body = Scaled.fmtDec(d.m.abs(), d.sc)
        val dot = body.indexOf('.')
        var ip = if (dot < 0) body else body.substring(0, dot)
        val fp = if (dot < 0) "" else body.substring(dot + 1)
        if (comma) {
            val g = ArrayList<String>()
            while (ip.length > 3) {
                g.add(ip.substring(ip.length - 3))
                ip = ip.substring(0, ip.length - 3)
            }
            g.add(ip)
            val sb = StringBuilder()
            for (i in g.size - 1 downTo 0) {
                sb.append(g[i])
                if (i > 0) {
                    sb.append(',')
                }
            }
            ip = sb.toString()
        }
        var s = ip + (if (fp.isEmpty()) "" else ".$fp")
        if (fullwidth) {
            val res = StringBuilder()
            for (i in 0 until s.length) {
                val ch = s[i]
                if (ch == ',') {
                    res.append('，')
                } else if (ch == '.') {
                    res.append('．')
                } else {
                    res.append(FW_DIGIT[ch - '0'])
                }
            }
            s = res.toString()
        }
        if (neg) {
            s = when (ns) {
                0 -> (if (fullwidth) "－" else "-") + s
                1 -> "▲$s"
                2 -> "△$s"
                3 -> if (fullwidth) "（$s）" else "($s)"
                else -> s + (if (fullwidth) "－" else "-")
            }
        }
        val tw = width(s)
        if (tw > w && w > 0) {
            throw HikariKitError.range("幅に入りません", ReportErrorCodes.TEXT_TOO_WIDE)
        }
        val pad = if (fullwidth) "　" else " "
        if (w > 0) {
            val unit = if (fullwidth) 2 else 1
            val k = (w - tw) / unit
            s = rep(pad, k) + s
            if ((w - tw) % unit != 0) {
                s = " $s"
            }
        }
        return s
    }
}
