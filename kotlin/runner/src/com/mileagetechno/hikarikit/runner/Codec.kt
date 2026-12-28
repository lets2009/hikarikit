package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.ComErrorCodes
import java.time.DateTimeException
import java.time.LocalDate

/** 値の読み書き（docs/runner-protocol.md「値の書き方」）。 */
object Codec {
    const val NULL = "!NULL"

    fun unescape(s: String): String {
        if (s.indexOf('\\') < 0) return s
        val sb = StringBuilder()
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (c == '\\' && i + 1 < s.length && "tnr\\".indexOf(s[i + 1]) >= 0) {
                val n = s[i + 1]
                sb.append(if (n == 't') '\t' else if (n == 'n') '\n' else if (n == 'r') '\r' else '\\')
                i += 2
            } else {
                sb.append(c)
                i++
            }
        }
        return sb.toString()
    }

    fun escape(s: String): String = s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")

    /** 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る。要素の「\」はまだ外さない。 */
    fun splitUnescaped(s: String, sep: Char): List<String> {
        val parts = ArrayList<String>()
        val cur = StringBuilder()
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (c == '\\' && i + 1 < s.length) {
                cur.append(s, i, i + 2)
                i += 2
            } else if (c == sep) {
                parts.add(cur.toString())
                cur.setLength(0)
                i++
            } else {
                cur.append(c)
                i++
            }
        }
        parts.add(cur.toString())
        return parts
    }

    fun cellUnescape(s: String): String {
        val sb = StringBuilder()
        var i = 0
        while (i < s.length) {
            val c = s[i]
            if (c == '\\' && i + 1 < s.length && ";|\\tnr".indexOf(s[i + 1]) >= 0) {
                val n = s[i + 1]
                sb.append(if (n == 't') '\t' else if (n == 'n') '\n' else if (n == 'r') '\r' else n)
                i += 2
            } else {
                sb.append(c)
                i++
            }
        }
        return sb.toString()
    }

    fun cellEscape(s: String): String =
        s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r")

    fun parseTable(s: String): List<List<String>> {
        val rows = ArrayList<List<String>>()
        if (s.isEmpty()) return rows
        for (r in splitUnescaped(s, ';')) rows.add(splitUnescaped(r, '|').map { cellUnescape(it) })
        return rows
    }

    fun formatTable(rows: List<List<String>>): String =
        rows.joinToString(";") { r -> r.joinToString("|") { cellEscape(it) } }

    /** インボイスの欄の整数（税率・金額）。ASCII の -?[0-9]+ で 64 ビットに入るものだけ。外は !INVALID。 */
    fun cellLong(s: String): Long {
        // 共通の部品なので、money の番号は文字列で書く（分野を絞った組み立てでも動くように）
        val head = if (s.codePointCount(0, s.length) > 40) s.substring(0, s.offsetByCodePoints(0, 40)) else s
        if (!isInt(s)) throw Err("!INVALID", "[HK-MONEY-0006] 税率・金額が整数ではありません: $head")
        return s.toLongOrNull() ?: throw Err("!INVALID", "[HK-MONEY-0006] 税率・金額が整数ではありません: $head")
    }

    private fun isInt(s: String): Boolean {
        val st = if (s.startsWith("-")) 1 else 0
        if (s.length == st) return false
        for (i in st until s.length) if (s[i] < '0' || s[i] > '9') return false
        return true
    }

    private fun isDateShape(s: String): Boolean {
        if (s.length != 10 || s[4] != '-' || s[7] != '-') return false
        for (i in 0 until 10) if (i != 4 && i != 7 && (s[i] < '0' || s[i] > '9')) return false
        return true
    }

    private fun hex(c: Char): Int = when (c) {
        in '0'..'9' -> c - '0'
        in 'a'..'f' -> c - 'a' + 10
        else -> throw ProtocolException("16 進（小文字・偶数桁）ではありません")
    }

    /** 型 t（int long string bool date enum bytes table list:型）の文字列を値にする。 */
    fun parse(t: String, s: String): Any {
        if (t.startsWith("list:")) {
            val out = ArrayList<Any>()
            if (s.isEmpty()) return out
            for (x in splitUnescaped(s, '|')) out.add(parse(t.substring(5), cellUnescape(x)))
            return out
        }
        when (t) {
            "int", "enum" -> {
                if (!isInt(s)) throw ProtocolException("整数ではありません: $s")
                return s.toIntOrNull() ?: throw ProtocolException("32 ビットに入らない整数です: $s")
            }
            "long" -> {
                if (!isInt(s)) throw ProtocolException("整数ではありません: $s")
                return s.toLongOrNull() ?: throw ProtocolException("64 ビットに入らない整数です: $s")
            }
            "string" -> return unescape(s)
            "bool" -> {
                if (s != "true" && s != "false") throw ProtocolException("true / false ではありません: $s")
                return s == "true"
            }
            "date" -> {
                if (!isDateShape(s)) throw ProtocolException("日付（YYYY-MM-DD）ではありません: $s")
                try {
                    val d = LocalDate.parse(s)
                    if (d.year < 1) throw Err("!INVALID", "[${ComErrorCodes.NO_SUCH_DATE}] 存在しない日付です: $s")
                    return d
                } catch (e: DateTimeException) {
                    // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
                    throw Err("!INVALID", "[${ComErrorCodes.NO_SUCH_DATE}] 存在しない日付です: $s")
                }
            }
            "bytes" -> {
                if (s.length % 2 != 0) throw ProtocolException("16 進ではありません")
                return ByteArray(s.length / 2) { (hex(s[2 * it]) * 16 + hex(s[2 * it + 1])).toByte() }
            }
            "table" -> return parseTable(s)
        }
        throw ProtocolException("知らない型: $t")
    }

    @Suppress("UNCHECKED_CAST")
    fun format(t: String, v: Any?): String {
        if (v == null) return NULL
        if (t.startsWith("list:")) return (v as List<Any?>).joinToString("|") { format(t.substring(5), it) }
        return when (t) {
            "int", "long", "enum" -> v.toString()
            "string" -> escape(v as String)
            "bool" -> if (v as Boolean) "true" else "false"
            "date" -> v.toString()
            "bytes" -> {
                val h = "0123456789abcdef"
                val b = v as ByteArray
                val sb = StringBuilder(b.size * 2)
                for (x in b) sb.append(h[(x.toInt() shr 4) and 15]).append(h[x.toInt() and 15])
                sb.toString()
            }
            "table" -> formatTable(v as List<List<String>>)
            else -> throw ProtocolException("知らない型: $t")
        }
    }
}
