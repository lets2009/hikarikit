package com.mileagetechno.hikarikit.textcheck

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.encoding.codePointsOf

/** 文字の整え（docs/text-check.md）。空白の範囲 scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。 */
object Clean {
    private fun isWs(o: Int, scope: Int): Boolean {
        if (scope == 0) return o == 0x20 || o == 0x3000 || o == 0xA0 || o == 0x09
        return (o in 0x09..0x0D) || o == 0x20 || o == 0x85 || o == 0xA0 || o == 0x1680 || (o in 0x2000..0x200A) ||
            o == 0x2028 || o == 0x2029 || o == 0x202F || o == 0x205F || o == 0x3000
    }

    private fun scopeOk(scope: Int) {
        if (scope != 0 && scope != 1) throw HikariKitError.invalidMsg("空白の範囲の番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    private fun build(c: IntArray, from: Int, to: Int): String {
        val sb = StringBuilder(to - from)
        for (i in from until to) sb.appendCodePoint(c[i])
        return sb.toString()
    }

    /** 前後の空白を取り除く。mode 0 両端・1 前だけ・2 後ろだけ。 */
    @JvmStatic
    fun trim(s: String, scope: Int, mode: Int): String {
        try {
            return trimImpl(s, scope, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_TRIM, arrayOf<Any?>(s, scope, mode))
        }
    }

    private fun trimImpl(s: String, scope: Int, mode: Int): String {
        scopeOk(scope)
        if (mode < 0 || mode > 2) throw HikariKitError.invalidMsg("取り除く側の番号が不正です", ComErrorCodes.BAD_ENUM)
        val c = codePointsOf(s)
        var a = 0
        var b = c.size
        if (mode == 0 || mode == 1) {
            while (a < b && isWs(c[a], scope)) a++
        }
        if (mode == 0 || mode == 2) {
            while (b > a && isWs(c[b - 1], scope)) b--
        }
        return build(c, a, b)
    }

    /** 空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。 */
    @JvmStatic
    fun squeezeSpaces(s: String, scope: Int, keep: Int): String {
        try {
            return squeezeSpacesImpl(s, scope, keep)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_SQUEEZE_SPACES, arrayOf<Any?>(s, scope, keep))
        }
    }

    private fun squeezeSpacesImpl(s: String, scope: Int, keep: Int): String {
        scopeOk(scope)
        if (keep != 0 && keep != 1) throw HikariKitError.invalidMsg("残し方の番号が不正です", ComErrorCodes.BAD_ENUM)
        val c = codePointsOf(s)
        val out = StringBuilder(s.length)
        var i = 0
        while (i < c.size) {
            if (isWs(c[i], scope)) {
                var j = i
                while (j < c.size && isWs(c[j], scope)) j++
                out.appendCodePoint(if (keep == 0) 0x20 else c[i])
                i = j
            } else {
                out.appendCodePoint(c[i])
                i++
            }
        }
        return out.toString()
    }

    /** CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。 */
    @JvmStatic
    fun normalizeNewline(s: String, style: Int): String {
        try {
            return normalizeNewlineImpl(s, style)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_NORMALIZE_NEWLINE, arrayOf<Any?>(s, style))
        }
    }

    private fun normalizeNewlineImpl(s: String, style: Int): String {
        if (style < 0 || style > 2) throw HikariKitError.invalidMsg("改行の番号が不正です", ComErrorCodes.BAD_ENUM)
        val nl = if (style == 0) "\r\n" else if (style == 1) "\n" else "\r"
        val out = StringBuilder(s.length)
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (c == '\r') {
                out.append(nl)
                i += if (i + 1 < s.length && s[i + 1] == '\n') 2 else 1
            } else if (c == '\n') {
                out.append(nl)
                i++
            } else {
                out.append(c)
                i++
            }
        }
        return out.toString()
    }

    /** 先頭が U+FEFF か。 */
    @JvmStatic
    fun hasBom(s: String): Boolean = s.isNotEmpty() && s[0] == '﻿'

    /** 先頭の U+FEFF を 1 つだけ取り除く。 */
    @JvmStatic
    fun stripBom(s: String): String = if (hasBom(s)) s.substring(1) else s

    /** 先頭が U+FEFF でなければ付ける。 */
    @JvmStatic
    fun addBom(s: String): String = if (hasBom(s)) s else "﻿$s"

    /** [Kind.findControl] と同じ種類の文字を取り除く。 */
    @JvmStatic
    fun removeControl(s: String, flags: Int): String {
        try {
            return removeControlImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_CLEAN_REMOVE_CONTROL, arrayOf<Any?>(s, flags))
        }
    }

    private fun removeControlImpl(s: String, flags: Int): String {
        if (flags < 0 || flags > 15) throw HikariKitError.invalidMsg("flags が不正です", TextCheckErrorCodes.BAD_FLAGS)
        val out = StringBuilder(s.length)
        for (cp in codePointsOf(s)) {
            if (!Kind.isCtl(cp, flags)) out.appendCodePoint(cp)
        }
        return out.toString()
    }
}
