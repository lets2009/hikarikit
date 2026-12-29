package com.mileagetechno.hikarikit.csv

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/**
 * 項目と 1 件（1 行）の読み書き。区切り delim: 0 `,`・1 タブ・2 `;`・3 `|`。
 * quote の mode: 0 必要なときだけ囲む（Excel と同じ）・1 すべて囲む・2 数字だけと空の項目以外を囲む。
 */
object Line {
    /** 項目を書く（区切り・`"`・CR・LF を含むときは `"` で囲み、中の `"` は 2 つにする）。 */
    @JvmStatic
    fun quoteField(s: String, delim: Int, mode: Int): String = try {
        quoteFieldImpl(s, delim, mode)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_QUOTE_FIELD, arrayOf<Any?>(s, delim, mode))
    }

    private fun quoteFieldImpl(s: String, delim: Int, mode: Int): String = Fmt.quote(s, Fmt.delim(delim), mode)

    /** 表計算で式として実行されうる先頭（`= + - @` タブ CR）の前に `'` を付ける。allowNumbers なら `-12.5` のような数はそのまま。 */
    @JvmStatic
    fun neutralizeFormula(s: String, allowNumbers: Boolean): String {
        if (s.isNotEmpty() && "=+-@\t\r".indexOf(s[0]) >= 0) {
            if (allowNumbers && Fmt.isPlainNumber(s)) return s
            return "'$s"
        }
        return s
    }

    /** 1 件の CSV 文字列 → 1 行だけの表。ちょうど 1 件でなければ !PARSE。 */
    @JvmStatic
    fun parseRecord(text: String, delim: Int): List<List<String>> {
        try {
            return parseRecordImpl(text, delim)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_PARSE_RECORD, arrayOf<Any?>(text, delim))
        }
    }

    private fun parseRecordImpl(text: String, delim: Int): List<List<String>> {
        val d = Fmt.delim(delim)
        val recs = Fmt.parseRecords(text, d)
        if (recs.size != 1) throw HikariKitError.parse("1 件ではありません", null, CsvErrorCodes.NOT_ONE_RECORD)
        return recs
    }

    /** 1 行だけの表 → 1 件の CSV 文字列（行が 1 つでなければ !INVALID）。 */
    @JvmStatic
    fun formatRecord(table: List<List<String>>, delim: Int, mode: Int): String {
        try {
            return formatRecordImpl(table, delim, mode)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_LINE_FORMAT_RECORD, arrayOf<Any?>(table, delim, mode))
        }
    }

    private fun formatRecordImpl(table: List<List<String>>, delim: Int, mode: Int): String {
        val d = Fmt.delim(delim)
        if (table.size != 1) throw HikariKitError.invalidMsg("1 行ではありません", CsvErrorCodes.NOT_ONE_ROW)
        return joinRow(table[0], d, mode)
    }

    internal fun joinRow(row: List<String>, d: Char, mode: Int): String {
        val q = ArrayList<String>(row.size)
        for (c in row) q.add(Fmt.quote(c, d, mode))
        val sb = StringBuilder()
        for (i in q.indices) {
            if (i > 0) sb.append(d)
            sb.append(q[i])
        }
        return sb.toString()
    }
}
