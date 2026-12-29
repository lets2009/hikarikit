package com.mileagetechno.hikarikit.csv

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** CSV 全体の読み書き。 */
object Sheet {
    /** CSV 全体 → 表。bom が true なら先頭の BOM を読み飛ばす。閉じていない引用符などは !PARSE。件数が 1,000,000 超は !RANGE。 */
    @JvmStatic
    fun parse(text: String, delim: Int, bom: Boolean): List<List<String>> = try {
        parseImpl(text, delim, bom)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_PARSE, arrayOf<Any?>(text, delim, bom))
    }

    private fun parseImpl(text: String, delim: Int, bom: Boolean): List<List<String>> = Fmt.sheetParse(text, delim, bom)

    /** 表 → CSV 全体。newline 0 CRLF・1 LF・2 CR。flags 1 先頭に BOM・2 最後の行にも改行（0〜3）。 */
    @JvmStatic
    fun format(table: List<List<String>>, delim: Int, newline: Int, mode: Int, flags: Int): String {
        try {
            return formatImpl(table, delim, newline, mode, flags)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_FORMAT, arrayOf<Any?>(table, delim, newline, mode, flags))
        }
    }

    private fun formatImpl(table: List<List<String>>, delim: Int, newline: Int, mode: Int, flags: Int): String {
        val d = Fmt.delim(delim)
        if (newline < 0 || newline > 2) throw HikariKitError.invalidMsg("改行の番号が不正です", ComErrorCodes.BAD_ENUM)
        if (flags < 0 || flags > 3) throw HikariKitError.invalidMsg("flags が不正です", CsvErrorCodes.BAD_FLAGS)
        val nl = if (newline == 0) "\r\n" else if (newline == 1) "\n" else "\r"
        val sb = StringBuilder()
        if ((flags and 1) != 0) sb.append(Fmt.BOM)
        for (i in table.indices) {
            if (i > 0) sb.append(nl)
            sb.append(Line.joinRow(table[i], d, mode))
        }
        if ((flags and 2) != 0 && table.isNotEmpty()) sb.append(nl)
        return sb.toString()
    }

    /** 区切り（0〜3）を推定する（引用符の外の、最初の行で数えた個数が最大のもの。同数は番号の小さい方）。 */
    @JvmStatic
    fun detectDelimiter(text: String): Int {
        val t = if (text.startsWith(Fmt.BOM)) text.substring(1) else text
        val counts = IntArray(4)
        val ds = charArrayOf(',', '\t', ';', '|')
        var inq = false
        var i = 0
        while (i < t.length) {
            val c = t[i]
            if (c == '"') {
                if (inq && i + 1 < t.length && t[i + 1] == '"') {
                    i += 2
                    continue
                }
                inq = !inq
            } else if (!inq) {
                if (c == '\r' || c == '\n') {
                    if (counts[0] + counts[1] + counts[2] + counts[3] > 0) break
                } else {
                    for (k in 0 until 4) {
                        if (c == ds[k]) counts[k]++
                    }
                }
            }
            i++
        }
        var best = 0
        var bc = counts[0]
        for (k in 1 until 4) {
            if (counts[k] > bc) {
                best = k
                bc = counts[k]
            }
        }
        return best
    }

    /** 件数（BOM は読み飛ばす）。 */
    @JvmStatic
    fun recordCount(text: String, delim: Int): Long = try {
        recordCountImpl(text, delim)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_RECORD_COUNT, arrayOf<Any?>(text, delim))
    }

    private fun recordCountImpl(text: String, delim: Int): Long = Fmt.sheetParse(text, delim, true).size.toLong()

    /** 各行の項目の数。 */
    @JvmStatic
    fun columnCounts(text: String, delim: Int): List<Int> {
        try {
            return columnCountsImpl(text, delim)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_COLUMN_COUNTS, arrayOf<Any?>(text, delim))
        }
    }

    private fun columnCountsImpl(text: String, delim: Int): List<Int> {
        val recs = Fmt.sheetParse(text, delim, true)
        val out = ArrayList<Int>(recs.size)
        for (r in recs) out.add(r.size)
        return out
    }

    /** 項目の数が違う最初の行（1 始まり）。全部同じなら 0。expected 0 は 1 行目に合わせる。負は !INVALID。 */
    @JvmStatic
    fun checkColumns(text: String, delim: Int, expected: Long): Long {
        try {
            return checkColumnsImpl(text, delim, expected)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_CHECK_COLUMNS, arrayOf<Any?>(text, delim, expected))
        }
    }

    private fun checkColumnsImpl(text: String, delim: Int, expected: Long): Long {
        if (expected < 0) throw HikariKitError.invalidMsg("項目の数が負です", CsvErrorCodes.NEGATIVE_COLUMN_COUNT)
        val counts = columnCounts(text, delim)
        if (counts.isEmpty()) return 0
        val want = if (expected == 0L) counts[0].toLong() else expected
        for (i in counts.indices) {
            if (counts[i].toLong() != want) return (i + 1).toLong()
        }
        return 0
    }

    /** row 行目（1 始まり）・col 列目の項目。範囲の外は null（実行役では !NULL）。row・col が 1 未満は !INVALID。 */
    @JvmStatic
    fun getCell(text: String, delim: Int, row: Long, col: Long): String? {
        try {
            return getCellImpl(text, delim, row, col)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_SHEET_GET_CELL, arrayOf<Any?>(text, delim, row, col))
        }
    }

    private fun getCellImpl(text: String, delim: Int, row: Long, col: Long): String? {
        if (row < 1 || col < 1) throw HikariKitError.invalidMsg("行・列は 1 以上です", CsvErrorCodes.ROW_COL_TOO_SMALL)
        val recs = Fmt.sheetParse(text, delim, true)
        if (row > recs.size || col > recs[(row - 1).toInt()].size) return null
        return recs[(row - 1).toInt()][(col - 1).toInt()]
    }
}
