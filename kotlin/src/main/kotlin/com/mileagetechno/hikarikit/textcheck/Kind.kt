package com.mileagetechno.hikarikit.textcheck

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.encoding.Cp932
import com.mileagetechno.hikarikit.encoding.codePointCountOf
import com.mileagetechno.hikarikit.encoding.codePointsOf

/**
 * 文字の検査（docs/text-check.md）。文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。
 * 言語の文字クラス・地域設定・浮動小数点は使わない。`is*` は空の文字列なら false。位置を返す関数は、無ければ -1。
 * flags は足し合わせる整数（決めたビット以外は !INVALID）。CP932 の表は `encoding` を使う。
 */
object Kind {
    private const val SPACE_FULL = 0x3000
    private const val SPACE_HALF = 0x20

    // ---------------------------------------------------------------- 文字の集まり
    /** ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない）。 */
    private fun zkana(o: Int): Boolean = (o in 0x30A1..0x30FA) || (o in 0x30FC..0x30FE)

    /** ｦ〜ﾟ（ｰ ﾞ ﾟ を含む）。 */
    private fun hkana(o: Int): Boolean = o in 0xFF66..0xFF9F

    /** ぁ〜ゖ・ゝ・ゞ・ー。 */
    private fun hira(o: Int): Boolean = (o in 0x3041..0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC

    private fun flagsOk(flags: Int, mx: Int) {
        if (flags < 0 || flags > mx) throw HikariKitError.invalidMsg("flags が不正です", TextCheckErrorCodes.BAD_FLAGS)
    }

    private fun alnumCh(o: Int, width: Int, letters: Boolean): Boolean {
        val half = (o in 0x30..0x39) || (letters && ((o in 0x41..0x5A) || (o in 0x61..0x7A)))
        val full = (o in 0xFF10..0xFF19) || (letters && ((o in 0xFF21..0xFF3A) || (o in 0xFF41..0xFF5A)))
        if (width == 0) return half
        if (width == 1) return full
        return half || full
    }

    /** CP932 の 2 バイトのコード（無い・1 バイト文字は -1）。 */
    private fun code(cp: Int): Int {
        val b = Cp932.encodeChar(cp)
        if (b == null || b.size != 2) return -1
        return ((b[0].toInt() and 0xFF) shl 8) or (b[1].toInt() and 0xFF)
    }

    private fun level(o: Int): Int {
        if (o < 0x80 || (o in 0xFF61..0xFF9F)) return 0
        val code = code(o)
        if (code < 0) return -1
        val lead = code shr 8
        val trail = code and 0xFF
        val row = (lead - (if (lead <= 0x9F) 0x81 else 0xC1)) * 2 + 1 + (if (trail >= 0x9F) 1 else 0)
        if (row <= 8) return 1 // row は 1 以上
        if (row in 16..47) return 2
        if (row in 48..84) return 3
        return 4
    }

    private fun invisible(o: Int): Boolean =
        o == 0xAD || o == 0x061C || o == 0x180E || o == 0xFEFF || (o in 0x200B..0x200F) ||
            (o in 0x202A..0x202E) || (o in 0x2060..0x2064) || (o in 0x2066..0x206F)

    /** find_control・remove_control が数える種類の文字か。 */
    internal fun isCtl(o: Int, flags: Int): Boolean {
        if ((flags and 1) != 0 && ((o <= 0x1F && o != 9 && o != 10 && o != 13) || o == 0x7F || (o in 0x80..0x9F))) return true
        if ((flags and 2) != 0 && (o == 9 || o == 10 || o == 13)) return true
        if ((flags and 4) != 0 && invisible(o)) return true
        return (flags and 8) != 0 && ((o in 0xE000..0xF8FF) || (o in 0xF0000..0xFFFFD) || (o in 0x100000..0x10FFFD))
    }

    private fun isDigit(c: Char): Boolean = c in '0'..'9'

    /** 半角数字 7 桁（ハイフンを除いたもの）。形が違えば null。 */
    private fun postalDigits(s: String, style: Int): String? {
        if (style < 0 || style > 2) throw HikariKitError.invalidMsg("形の番号が不正です", ComErrorCodes.BAD_ENUM)
        val d: String = if (s.length == 8 && s[3] == '-' && (style == 0 || style == 2)) {
            s.substring(0, 3) + s.substring(4)
        } else if (s.length == 7 && (style == 1 || style == 2)) {
            s
        } else {
            return null
        }
        for (c in d) {
            if (!isDigit(c)) return null
        }
        return d
    }

    private fun atext(c: Char): Boolean =
        (c in 'A'..'Z') || (c in 'a'..'z') || (c in '0'..'9') || "!#\$%&'*+-/=?^_`{|}~".indexOf(c) >= 0

    private fun labelCh(c: Char): Boolean = (c in 'A'..'Z') || (c in 'a'..'z') || (c in '0'..'9') || c == '-'

    // ---------------------------------------------------------------- 文字の種類
    /** 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。 */
    @JvmStatic
    fun isZenkakuKana(s: String, flags: Int): Boolean {
        try {
            return isZenkakuKanaImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_ZENKAKU_KANA, arrayOf<Any?>(s, flags))
        }
    }

    private fun isZenkakuKanaImpl(s: String, flags: Int): Boolean {
        flagsOk(flags, 3)
        if (s.isEmpty()) return false
        for (o in codePointsOf(s)) {
            if (zkana(o)) continue
            if ((flags and 1) != 0 && (o == SPACE_FULL || o == SPACE_HALF)) continue
            if ((flags and 2) != 0 && o == 0x30FB) continue
            return false
        }
        return true
    }

    /** 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。 */
    @JvmStatic
    fun isHankakuKana(s: String, flags: Int): Boolean {
        try {
            return isHankakuKanaImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_HANKAKU_KANA, arrayOf<Any?>(s, flags))
        }
    }

    private fun isHankakuKanaImpl(s: String, flags: Int): Boolean {
        flagsOk(flags, 7)
        if (s.isEmpty()) return false
        for (o in codePointsOf(s)) {
            if (hkana(o)) continue
            if ((flags and 1) != 0 && o == SPACE_HALF) continue
            if ((flags and 2) != 0 && o == 0xFF65) continue
            if ((flags and 4) != 0 && o in 0xFF61..0xFF64) continue
            return false
        }
        return true
    }

    /** 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。 */
    @JvmStatic
    fun isHiragana(s: String, flags: Int): Boolean {
        try {
            return isHiraganaImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_HIRAGANA, arrayOf<Any?>(s, flags))
        }
    }

    private fun isHiraganaImpl(s: String, flags: Int): Boolean {
        flagsOk(flags, 3)
        if (s.isEmpty()) return false
        for (o in codePointsOf(s)) {
            if (hira(o)) continue
            if ((flags and 1) != 0 && (o == SPACE_FULL || o == SPACE_HALF)) continue
            if ((flags and 2) != 0 && o == 0x30FB) continue
            return false
        }
        return true
    }

    private fun allWidth(s: String, width: Int, letters: Boolean): Boolean {
        if (width < 0 || width > 2) throw HikariKitError.invalidMsg("幅の番号が不正です", ComErrorCodes.BAD_ENUM)
        if (s.isEmpty()) return false
        for (o in codePointsOf(s)) {
            if (!alnumCh(o, width, letters)) return false
        }
        return true
    }

    /** 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。 */
    @JvmStatic
    fun isAlnum(s: String, width: Int): Boolean = try {
        isAlnumImpl(s, width)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_ALNUM, arrayOf<Any?>(s, width))
    }

    private fun isAlnumImpl(s: String, width: Int): Boolean = allWidth(s, width, true)

    /** 数字だけ。width は [isAlnum] と同じ。 */
    @JvmStatic
    fun isDigits(s: String, width: Int): Boolean = try {
        isDigitsImpl(s, width)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_DIGITS, arrayOf<Any?>(s, width))
    }

    private fun isDigitsImpl(s: String, width: Int): Boolean = allWidth(s, width, false)

    /** 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。 */
    @JvmStatic
    fun findPlatformDependent(s: String): Long {
        val c = codePointsOf(s)
        for (i in c.indices) {
            val code = code(c[i])
            if (code >= 0) {
                val lead = code shr 8
                if (lead == 0x87 || lead == 0xFA || lead == 0xFB || lead == 0xFC) return i.toLong()
            }
        }
        return -1
    }

    /**
     * 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・
     * -1 CP932 に無い。1 文字でなければ !INVALID。
     */
    @JvmStatic
    fun jisLevel(ch: String): Int {
        try {
            return jisLevelImpl(ch)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_JIS_LEVEL, arrayOf<Any?>(ch))
        }
    }

    private fun jisLevelImpl(ch: String): Int {
        if (codePointCountOf(ch) != 1) throw HikariKitError.invalidMsg("1 文字ではありません", TextCheckErrorCodes.NOT_ONE_CHAR)
        return level(ch.codePointAt(0))
    }

    /**
     * 全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。
     * singleByte が true なら半角（ASCII・半角カナ）も許す。
     */
    @JvmStatic
    fun isJisX0208(s: String, maxLevel: Int, singleByte: Boolean): Boolean {
        try {
            return isJisX0208Impl(s, maxLevel, singleByte)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_JIS_X0208, arrayOf<Any?>(s, maxLevel, singleByte))
        }
    }

    private fun isJisX0208Impl(s: String, maxLevel: Int, singleByte: Boolean): Boolean {
        if (maxLevel != 1 && maxLevel != 2) throw HikariKitError.invalidMsg("水準が不正です", TextCheckErrorCodes.BAD_LEVEL)
        if (s.isEmpty()) return false
        for (o in codePointsOf(s)) {
            when (level(o)) {
                0 -> if (!singleByte) return false
                1, 2 -> {}
                3 -> if (maxLevel < 2) return false
                else -> return false
            }
        }
        return true
    }

    /** U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。 */
    @JvmStatic
    fun findNonbmp(s: String): Long {
        val c = codePointsOf(s)
        for (i in c.indices) {
            if (c[i] >= 0x10000) return i.toLong()
        }
        return -1
    }

    /** U+10000 以上の字の数。 */
    @JvmStatic
    fun countNonbmp(s: String): Long {
        var n = 0L
        for (o in codePointsOf(s)) {
            if (o >= 0x10000) n++
        }
        return n
    }

    /** flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。 */
    @JvmStatic
    fun findControl(s: String, flags: Int): Long {
        try {
            return findControlImpl(s, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_FIND_CONTROL, arrayOf<Any?>(s, flags))
        }
    }

    private fun findControlImpl(s: String, flags: Int): Long {
        flagsOk(flags, 15)
        val c = codePointsOf(s)
        for (i in c.indices) {
            if (isCtl(c[i], flags)) return i.toLong()
        }
        return -1
    }

    /** 半角数字 3 桁＋4 桁。style 0 `123-4567`・1 `1234567`・2 どちらでも。実在は調べない。 */
    @JvmStatic
    fun isPostalCode(s: String, style: Int): Boolean = try {
        isPostalCodeImpl(s, style)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_POSTAL_CODE, arrayOf<Any?>(s, style))
    }

    private fun isPostalCodeImpl(s: String, style: Int): Boolean = postalDigits(s, style) != null

    /** どちらの形も受けて、hyphen が true なら `123-4567`、false なら `1234567`。形が違えば !INVALID。 */
    @JvmStatic
    fun formatPostalCode(s: String, hyphen: Boolean): String {
        try {
            return formatPostalCodeImpl(s, hyphen)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_FORMAT_POSTAL_CODE, arrayOf<Any?>(s, hyphen))
        }
    }

    private fun formatPostalCodeImpl(s: String, hyphen: Boolean): String {
        val d = postalDigits(s, 2) ?: throw HikariKitError.invalidMsg("郵便番号の形ではありません", TextCheckErrorCodes.BAD_POSTAL_FORMAT)
        return if (hyphen) d.substring(0, 3) + "-" + d.substring(3) else d
    }

    /** 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す。 */
    @JvmStatic
    fun isEmail(s: String, legacy: Boolean): Boolean {
        val at = s.indexOf('@')
        if (at < 0 || s.indexOf('@', at + 1) >= 0 || s.length > 254) return false
        val local = s.substring(0, at)
        val domain = s.substring(at + 1)
        if (local.length < 1 || local.length > 64 || domain.length < 1 || domain.length > 253) return false
        for (c in local) {
            if (c != '.' && !atext(c)) return false
        }
        if (!legacy && (local[0] == '.' || local[local.length - 1] == '.' || local.contains(".."))) return false
        val labels = domain.split(".")
        if (labels.size < 2) return false
        for (lb in labels) {
            if (lb.length < 1 || lb.length > 63 || lb[0] == '-' || lb[lb.length - 1] == '-') return false
            for (c in lb) {
                if (!labelCh(c)) return false
            }
        }
        val last = labels[labels.size - 1]
        for (c in last) {
            if (!isDigit(c)) return true
        }
        return false
    }

    private fun kanaOk(kind: Int, o: Int): Boolean = if (kind == 0) zkana(o) else if (kind == 1) hkana(o) else hira(o)

    private fun part(c: IntArray, from: Int, to: Int, kind: Int): Boolean {
        if (from >= to) return false
        for (i in from until to) {
            if (!kanaOk(kind, c[i])) return false
        }
        return true
    }

    /**
     * カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・
     * 2 どちらでも。
     */
    @JvmStatic
    fun isKanaName(s: String, kind: Int, sep: Int): Boolean {
        try {
            return isKanaNameImpl(s, kind, sep)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_KANA_NAME, arrayOf<Any?>(s, kind, sep))
        }
    }

    private fun isKanaNameImpl(s: String, kind: Int, sep: Int): Boolean {
        if (kind < 0 || kind > 2 || sep < 0 || sep > 2) throw HikariKitError.invalidMsg("種類・区切りの番号が不正です", ComErrorCodes.BAD_ENUM)
        val c = codePointsOf(s)
        var count = 0
        var idx = -1
        for (i in c.indices) {
            if (c[i] == SPACE_HALF || c[i] == SPACE_FULL) {
                count++
                idx = i
            }
        }
        if (count == 0) return (sep == 1 || sep == 2) && part(c, 0, c.size, kind)
        if (count != 1 || sep == 1) return false
        return part(c, 0, idx, kind) && part(c, idx + 1, c.size, kind)
    }
}
