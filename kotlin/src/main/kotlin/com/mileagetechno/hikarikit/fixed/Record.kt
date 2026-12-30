package com.mileagetechno.hikarikit.fixed

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Table
import com.mileagetechno.hikarikit.encoding.Cp932
import java.io.ByteArrayOutputStream

/**
 * 固定長のレコード（説明書_固定長モジュール.md）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。
 * 項目の定義（spec）は `名前:位置:長さ:種類` を `,` でつなぐ（位置は 1 始まり。種類 X 半角・M 全角・C 混在・9 数字・
 * S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
 */
object Record {
    private const val MAX_FIELDS = 1000

    /** 項目の定義 1 つ。 */
    private class Field(val name: String, val pos: Int, val len: Int, val kind: Char)

    private fun al(c: Char): Boolean = (c in 'A'..'Z') || (c in 'a'..'z')

    private fun isName(n: String): Boolean {
        if (n.isEmpty() || !(al(n[0]) || n[0] == '_')) return false
        for (c in n) {
            if (!(al(c) || (c in '0'..'9') || c == '_')) return false
        }
        return true
    }

    private fun digits(x: String): Boolean {
        if (x.isEmpty()) return false
        for (c in x) {
            if (c < '0' || c > '9') return false
        }
        return true
    }

    /** 項目の定義を読む。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。 */
    private fun parseSpec(spec: String): List<Field> {
        if (spec.isEmpty()) throw HikariKitError.invalid("1", "不正な値です", FixedErrorCodes.SPEC_EMPTY)
        val items = spec.split(",")
        if (items.size > MAX_FIELDS) throw HikariKitError.range("項目が多すぎます", FixedErrorCodes.TOO_MANY_FIELDS)
        val out = ArrayList<Field>()
        val names = HashSet<String>()
        for (n in 1..items.size) {
            val p = items[n - 1].split(":")
            if (p.size != 4 || !isName(p[0]) || !(p[3] == "X" || p[3] == "M" || p[3] == "C" || p[3] == "9" || p[3] == "S")) {
                throw HikariKitError.invalid(n.toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
            }
            for (k in 1..2) {
                if (!digits(p[k]) || p[k].length > 9) throw HikariKitError.invalid(n.toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
            }
            val pos = p[1].toInt()
            val ln = p[2].toInt()
            if (pos < 1 || ln < 1) throw HikariKitError.invalid(n.toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
            if (pos.toLong() + ln - 1 > Width.MAX_WIDTH) throw HikariKitError.range("レコードが長すぎます", FixedErrorCodes.RECORD_TOO_LONG)
            val kind = p[3][0]
            if (kind == 'M' && ln % 2 != 0) throw HikariKitError.invalid(n.toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
            if (p[0][0] != '_') {
                if (names.contains(p[0])) throw HikariKitError.invalid(n.toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
                names.add(p[0])
            }
            out.add(Field(p[0], pos, ln, kind))
        }
        // 開始位置・終わり・番号の順に並べ、隣どうしの重なりを調べる（重なりは後ろの項目の番号）
        val spans = ArrayList<IntArray>(out.size)
        for (i in out.indices) {
            val f = out[i]
            spans.add(intArrayOf(f.pos, f.pos + f.len - 1, i + 1))
        }
        // 開始・終わり・項目の番号の順（項目の番号は重ならないので、ここで必ず決まる）
        spans.sortWith { a, b ->
            if (a[0] != b[0]) a[0].compareTo(b[0]) else if (a[1] != b[1]) a[1].compareTo(b[1]) else a[2].compareTo(b[2])
        }
        for (i in 0 until spans.size - 1) {
            val a = spans[i]
            val b = spans[i + 1]
            if (b[0] <= a[1]) throw HikariKitError.invalid(maxOf(a[2], b[2]).toString(), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION)
        }
        return out
    }

    private fun recLen(fields: List<Field>): Int {
        var m = 0
        for (f in fields) m = maxOf(m, f.pos + f.len - 1)
        return m
    }

    /** 右の指定文字を取り除く。 */
    private fun rstrip(sb: StringBuilder, ch: Int): String {
        var end = sb.length
        while (end > 0 && sb[end - 1].code == ch) end--
        return sb.substring(0, end)
    }

    /** バイト列 → 値。形が合わなければ !PARSE。 */
    private fun decodeField(data: ByteArray, from: Int, len: Int, kind: Char): String {
        val raw = data.copyOfRange(from, from + len)
        val sb = StringBuilder()
        var allSingle = true
        var allDouble = true
        var i = 0
        while (i < raw.size) {
            val a = Cp932.decodeAt(raw, i)
            if (a.cp < 0) throw HikariKitError.parse("CP932 として読めません", null, FixedErrorCodes.BAD_CP932_BYTES)
            if (a.len != 1) allSingle = false
            if (a.len != 2) allDouble = false
            sb.appendCodePoint(a.cp)
            i += a.len
        }
        if (kind == 'X') {
            if (!allSingle) throw HikariKitError.parse("半角の項目に全角があります", null, FixedErrorCodes.FIELD_KIND_MISMATCH)
            return rstrip(sb, ' '.code)
        }
        if (kind == 'M') {
            if (!allDouble) throw HikariKitError.parse("全角の項目に半角があります", null, FixedErrorCodes.FIELD_KIND_MISMATCH)
            return rstrip(sb, 0x3000)
        }
        if (kind == 'C') return rstrip(sb, ' '.code)
        for (b in raw) {
            if ((b.toInt() and 0xFF) >= 0x80) throw HikariKitError.parse("数字の項目に半角英数以外があります", null, FixedErrorCodes.NOT_A_NUMBER)
        }
        var t = String(CharArray(raw.size) { (raw[it].toInt() and 0xFF).toChar() })
        var blank = true
        for (c in t) {
            if (c != ' ') blank = false
        }
        if (blank) return ""
        // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
        var neg = false
        if (kind == 'S' && (t[0] == '-' || t[0] == '+')) {
            neg = t[0] == '-'
            t = t.substring(1)
        }
        if (!digits(t)) throw HikariKitError.parse("数字の項目が数字ではありません", null, FixedErrorCodes.NOT_A_NUMBER)
        var z = 0
        while (z < t.length && t[z] == '0') z++
        t = if (z == t.length) "0" else t.substring(z)
        return if (neg && t != "0") "-$t" else t
    }

    private fun splitBytes(data: ByteArray, spec: String): List<List<String>> {
        val fields = parseSpec(spec)
        if (data.size != recLen(fields)) throw HikariKitError.parse("レコードの長さが定義と違います", null, FixedErrorCodes.RECORD_LENGTH_MISMATCH)
        val out = ArrayList<List<String>>()
        for (f in fields) {
            if (f.name[0] == '_') continue
            out.add(listOf(f.name, decodeField(data, f.pos - 1, f.len, f.kind)))
        }
        return out
    }

    private fun lineBytes(line: String): ByteArray {
        val out = ByteArrayOutputStream()
        var i = 0
        var pos = 0
        while (i < line.length) {
            val cp = line.codePointAt(i)
            i += Character.charCount(cp)
            val b = Cp932.encodeChar(cp) ?: throw HikariKitError.invalid(pos.toString(), "不正な値です", FixedErrorCodes.CHAR_NOT_IN_CP932)
            out.write(b, 0, b.size)
            pos++
        }
        return out.toByteArray()
    }

    /** 値 → ちょうど len バイト。 */
    private fun encodeField(name: String, value: String, len: Int, kind: Char): ByteArray {
        val b: ByteArray = try {
            lineBytes(value)
        } catch (e: HikariKitError) {
            throw HikariKitError.invalid(name, "不正な値です", e.errorCode)
        }
        val pad: ByteArray
        val chars = value.codePointCount(0, value.length)
        if (kind == 'X') {
            for (x in b) {
                val u = x.toInt() and 0xFF
                if (u >= 0x80 && !(u in 0xA1..0xDF)) throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_KIND_MISMATCH)
            }
            // 1 バイトの文字だけが残るので、バイトの数は文字の数と同じ
            pad = byteArrayOf(' '.code.toByte())
        } else if (kind == 'M') {
            if (b.size != 2 * chars) throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_KIND_MISMATCH)
            pad = Cp932.encodeChar(0x3000)!!
        } else if (kind == 'C') {
            pad = byteArrayOf(' '.code.toByte())
        } else {
            if (value.isEmpty()) {
                val sp = ByteArray(len)
                sp.fill(' '.code.toByte())
                return sp
            }
            var t = value
            var neg = false
            if (kind == 'S' && t[0] == '-') {
                neg = true
                t = t.substring(1)
            }
            if (!digits(t)) throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_NOT_A_NUMBER)
            var z = 0
            while (z < t.length && t[z] == '0') z++
            t = if (z == t.length) "0" else t.substring(z)
            if (t == "0") neg = false
            val digitLen = t.length + (if (neg) 1 else 0)
            if (digitLen > len) throw HikariKitError.range("桁があふれます", FixedErrorCodes.DIGITS_OVERFLOW)
            val sb = StringBuilder(len)
            if (neg) sb.append('-')
            for (k in digitLen until len) sb.append('0')
            sb.append(t)
            return ByteArray(sb.length) { sb[it].code.toByte() }
        }
        if (b.size > len) throw HikariKitError.range("項目の長さを超えています", FixedErrorCodes.VALUE_TOO_LONG)
        val out = ByteArray(len)
        System.arraycopy(b, 0, out, 0, b.size)
        var off = b.size
        for (k in 0 until (len - b.size) / pad.size) {
            System.arraycopy(pad, 0, out, off, pad.size)
            off += pad.size
        }
        return out
    }

    private fun joinBytes(spec: String, table: List<List<String>>): ByteArray {
        Table.needColumns(table, 2) // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
        val fields = parseSpec(spec)
        val vals = LinkedHashMap<String, String>()
        for (row in table) {
            if (vals.containsKey(row[0])) throw HikariKitError.invalid(row[0], "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH)
            vals[row[0]] = row[1]
        }
        val names = HashSet<String>()
        for (f in fields) {
            if (f.name[0] != '_') names.add(f.name)
        }
        for (k in vals.keys) {
            if (!names.contains(k)) throw HikariKitError.invalid(k, "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH)
        }
        val buf = ByteArray(recLen(fields))
        buf.fill(' '.code.toByte())
        for (f in fields) {
            if (f.name[0] == '_') continue
            val v = vals[f.name] ?: throw HikariKitError.invalid(f.name, "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH)
            val enc = encodeField(f.name, v, f.len, f.kind)
            System.arraycopy(enc, 0, buf, f.pos - 1, f.len)
        }
        return buf
    }

    /** レコードの長さ（バイト。項目の終わりの最大の位置）。 */
    @JvmStatic
    fun recordLength(spec: String): Long = try {
        recordLengthImpl(spec)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_RECORD_LENGTH, arrayOf<Any?>(spec))
    }

    private fun recordLengthImpl(spec: String): Long = recLen(parseSpec(spec)).toLong()

    /**
     * 1 行（文字列）を項目に切る → 行 {名前, 値} の表（名前が `_` で始まる項目は含めない）。
     * CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。
     */
    @JvmStatic
    fun split(line: String, spec: String): List<List<String>> {
        try {
            return splitImpl(line, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_SPLIT, arrayOf<Any?>(line, spec))
        }
    }

    private fun splitImpl(line: String, spec: String): List<List<String>> {
        parseSpec(spec)
        return splitBytes(lineBytes(line), spec)
    }

    /** 1 レコード（CP932 のバイト列）を項目に切る。 */
    @JvmStatic
    fun splitHex(data: ByteArray, spec: String): List<List<String>> = try {
        splitHexImpl(data, spec)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_SPLIT_HEX, arrayOf<Any?>(data, spec))
    }

    private fun splitHexImpl(data: ByteArray, spec: String): List<List<String>> = splitBytes(data, spec)

    /** 項目の表（行 {名前, 値}）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。 */
    @JvmStatic
    fun joinHex(spec: String, table: List<List<String>>): ByteArray = try {
        joinHexImpl(spec, table)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_JOIN_HEX, arrayOf<Any?>(spec, table))
    }

    private fun joinHexImpl(spec: String, table: List<List<String>>): ByteArray = joinBytes(spec, table)

    /** 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。 */
    @JvmStatic
    fun join(spec: String, table: List<List<String>>): String {
        try {
            return joinImpl(spec, table)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_JOIN, arrayOf<Any?>(spec, table))
        }
    }

    private fun joinImpl(spec: String, table: List<List<String>>): String {
        val b = joinBytes(spec, table)
        val out = StringBuilder()
        var i = 0
        while (i < b.size) {
            val a = Cp932.decodeAt(b, i)
            if (a.cp < 0) throw HikariKitError.invalidMsg("CP932 として読み戻せません")
            out.appendCodePoint(a.cp)
            i += a.len
        }
        return out.toString()
    }
}
