package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.bizcore.HikariKitError
import java.io.ByteArrayOutputStream

/** 変換表の 1 項目。[flag]: 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。 */
internal class TableEntry(val code: Int, val cps: IntArray, val flag: Int)

/** [TableCodec.find] の結果。 */
internal class Found(val length: Int, val single: Boolean, val code: Int)

/**
 * 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通）。言語の Charset は使わない。
 * [so]・[si] は -1 ならシフトなし。
 */
internal class TableCodec(sentries: List<TableEntry>, dentries: List<TableEntry>, private val so: Int, private val si: Int) {
    private val stateful = so >= 0
    private val sdec = HashMap<Int, IntArray>()
    private val senc = HashMap<Long, Long>()
    private val ddec = HashMap<Int, IntArray>()
    private val denc = HashMap<Long, Long>()
    private val leads = HashSet<Int>()
    private var maxseq = 1

    init {
        for (e in sentries) {
            if ((e.flag == 0 || e.flag == 3) && !sdec.containsKey(e.code)) sdec[e.code] = e.cps
            if (e.flag == 0 || e.flag == 1) put(senc, e)
        }
        for (e in dentries) {
            if ((e.flag == 0 || e.flag == 3) && !ddec.containsKey(e.code)) ddec[e.code] = e.cps
            if (e.flag == 0 || e.flag == 1) put(denc, e)
        }
        for (c in ddec.keys) leads.add(c shr 8)
    }

    private fun key(cps: IntArray, off: Int, len: Int): Long =
        if (len == 1) cps[off].toLong() else (1L shl 42) or (cps[off].toLong() shl 21) or cps[off + 1].toLong()

    private fun put(enc: HashMap<Long, Long>, e: TableEntry) {
        if (e.cps.size > maxseq) maxseq = e.cps.size
        val k = if (e.cps.size == 1 || e.cps.size == 2) key(e.cps, 0, e.cps.size) else -1L - e.cps.size
        val old = enc[k]
        val oldCode = if (old == null) 0L else old shr 1
        val oldFlag = if (old == null) 0L else old and 1L
        if (old == null || (e.flag == 0 && oldFlag != 0L) || (e.flag.toLong() == oldFlag && e.code < oldCode)) {
            enc[k] = (e.code.toLong() shl 1) or e.flag.toLong()
        }
    }

    /** s の位置 i 以降の先頭から変換できる最長の並び。無ければ null。 */
    fun find(s: IntArray, i: Int): Found? {
        val lens = if (maxseq >= 2) intArrayOf(2, 1) else intArrayOf(1)
        for (length in lens) {
            if (i + length <= s.size) {
                val k = key(s, i, length)
                var v = senc[k]
                if (v != null) return Found(length, true, (v shr 1).toInt())
                v = denc[k]
                if (v != null) return Found(length, false, (v shr 1).toInt())
            }
        }
        return null
    }

    /** onError 0 エラー（!INVALID@位置）・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす。 */
    fun encode(s: IntArray, onError: Int): ByteArray {
        val out = ByteArrayOutputStream()
        var shifted = false
        var i = 0
        while (i < s.size) {
            val r = find(s, i)
            if (r == null) {
                if (onError == 0) throw HikariKitError.invalid(i.toString(), "不正な値です", EncodingErrorCodes.CHAR_NOT_CONVERTIBLE)
                if (onError == 1) {
                    if (shifted) {
                        out.write(si)
                        shifted = false
                    }
                    out.write(SUBCHAR)
                }
                i++
                continue
            }
            if (r.single) {
                if (shifted) {
                    out.write(si)
                    shifted = false
                }
                out.write(r.code)
            } else {
                if (stateful && !shifted) {
                    out.write(so)
                    shifted = true
                }
                out.write(r.code shr 8)
                out.write(r.code and 0xFF)
            }
            i += r.length
        }
        if (shifted) out.write(si)
        return out.toByteArray()
    }

    private fun append(out: StringBuilder, cps: IntArray) {
        for (c in cps) out.appendCodePoint(c)
    }

    /** onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。 */
    fun decode(d: ByteArray, onError: Int): String {
        val out = StringBuilder()
        var shifted = false
        var i = 0
        val n = d.size
        while (i < n) {
            val b = d[i].toInt() and 0xFF
            if (stateful) {
                if (!shifted && b == so) {
                    shifted = true
                    i++
                    continue
                }
                if (b == si) {
                    shifted = false
                    i++
                    continue
                }
            }
            if (shifted || (!stateful && leads.contains(b) && !sdec.containsKey(b))) {
                if (i + 1 >= n) {
                    i += bad(out, onError, i, 1)
                    continue
                }
                val cps = ddec[(b shl 8) or (d[i + 1].toInt() and 0xFF)]
                if (cps == null) {
                    i += bad(out, onError, i, 2)
                } else {
                    append(out, cps)
                    i += 2
                }
                continue
            }
            val cps = sdec[b]
            if (cps == null) {
                i += bad(out, onError, i, 1)
            } else {
                append(out, cps)
                i++
            }
        }
        if (shifted && onError == 0) throw HikariKitError.invalid(n.toString(), "不正な値です", EncodingErrorCodes.BAD_BYTES)
        return out.toString()
    }

    private fun bad(out: StringBuilder, onError: Int, pos: Int, length: Int): Int {
        if (onError == 0) throw HikariKitError.invalid(pos.toString(), "不正な値です", EncodingErrorCodes.BAD_BYTES)
        if (onError == 1) out.append('�')
        return length
    }

    private companion object {
        /** 「代わりの文字」（?）。 */
        const val SUBCHAR = 0x3F
    }
}
