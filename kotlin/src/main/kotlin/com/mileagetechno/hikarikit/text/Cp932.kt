package com.mileagetechno.hikarikit.text

import java.util.Base64

/**
 * CP932（Windows の Shift_JIS）で表せない文字の検出。
 *
 * 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
 * 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
 * Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
 * [toCp932Safe] で化けない字に置き換えられる。
 */
object Cp932 {

    private val BITS: ByteArray = Base64.getDecoder().decode(Cp932Table.BITS_BASE64)

    /** 化けやすい 7 文字と、その置き換え先 */
    private const val UNSAFE = "〜−‖¢£¬—"
    private const val SAFE = "～－∥￠￡￢―"

    /** そのコードポイントを CP932 で表せるか */
    @JvmStatic
    fun isCp932Char(codePoint: Int): Boolean {
        if (codePoint < 0 || codePoint > 0xFFFF) {
            return false
        }
        return (BITS[codePoint shr 3].toInt() and (1 shl (codePoint and 7))) != 0
    }

    /** 全部 CP932 で表せるなら true */
    @JvmStatic
    fun isCp932(s: String): Boolean = findNonCp932(s) < 0

    /** CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ -1 */
    @JvmStatic
    fun findNonCp932(s: String): Int {
        var idx = 0
        var i = 0
        while (i < s.length) {
            val c = s.codePointAt(i)
            if (!isCp932Char(c)) {
                return idx
            }
            i += Character.charCount(c)
            idx++
        }
        return -1
    }

    /** 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える */
    @JvmStatic
    fun toCp932Safe(s: String): String {
        val sb = StringBuilder(s.length)
        for (c in s) {
            val k = UNSAFE.indexOf(c)
            sb.append(if (k >= 0) SAFE[k] else c)
        }
        return sb.toString()
    }
}
