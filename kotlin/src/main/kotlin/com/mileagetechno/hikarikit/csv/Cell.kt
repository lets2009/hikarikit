package com.mileagetechno.hikarikit.csv

import com.mileagetechno.hikarikit.ComErrorDetail
import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** Excel の列名（A〜XFD）・セル番地（`B2`・`$B$2`）・範囲（`A1:C3`）。列は 1〜16384、行は 1〜1048576。 */
object Cell {
    private fun isAsciiLetter(c: Char): Boolean = (c in 'A'..'Z') || (c in 'a'..'z')

    /** ASCII の英字だけの列名 → 列番号。XFD を超えたら途中で打ち切って !RANGE。 */
    private fun colNum(letters: String): Int {
        var v = 0
        for (c in letters) {
            val d = if (c >= 'a') c - 'a' + 1 else c - 'A' + 1
            v = v * 26 + d
            if (v > Fmt.MAX_COL) throw HikariKitError.range("列が XFD を超えています", CsvErrorCodes.COLUMN_BEYOND_XFD)
        }
        return v
    }

    private fun colName(n: Long): String {
        if (n < 1) throw HikariKitError.invalidMsg("列番号は 1 以上です", CsvErrorCodes.COLUMN_NUMBER_TOO_SMALL)
        if (n > Fmt.MAX_COL) throw HikariKitError.range("列番号が 16384 を超えています", CsvErrorCodes.COLUMN_BEYOND_XFD)
        val sb = StringBuilder()
        var v = n.toInt()
        while (v > 0) {
            sb.append((65 + (v - 1) % 26).toChar())
            v = (v - 1) / 26
        }
        return sb.reverse().toString()
    }

    /** セル番地 → {列, 行}。 */
    private fun refOf(s: String): IntArray {
        val i = if (s.startsWith("$")) 1 else 0
        var j = i
        while (j < s.length && isAsciiLetter(s[j])) j++
        val letters = s.substring(i, j)
        if (letters.isEmpty()) throw HikariKitError.invalidMsg("列の英字がありません", CsvErrorCodes.BAD_COLUMN_NAME)
        if (j < s.length && s[j] == '$') j++
        val digits = s.substring(j)
        if (!Fmt.digits(digits) || digits[0] == '0') throw HikariKitError.invalidMsg("行番号が不正です", CsvErrorCodes.BAD_ROW_NUMBER)
        val col = colNum(letters)
        if (digits.length > 7 || digits.toInt() > Fmt.MAX_ROW) throw HikariKitError.range("行が 1048576 を超えています", CsvErrorCodes.ROW_BEYOND_LIMIT)
        return intArrayOf(col, digits.toInt())
    }

    /** 列名 → 列番号（A=1・XFD=16384。大文字小文字は区別しない）。英字以外・空は !INVALID・XFD を超えると !RANGE。 */
    @JvmStatic
    fun columnToNumber(letters: String): Int {
        try {
            return columnToNumberImpl(letters)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_COLUMN_TO_NUMBER, arrayOf<Any?>(letters))
        }
    }

    private fun columnToNumberImpl(letters: String): Int {
        if (letters.isEmpty()) throw HikariKitError.invalidMsg("列名ではありません", CsvErrorCodes.BAD_COLUMN_NAME)
        for (c in letters) {
            if (!isAsciiLetter(c)) throw HikariKitError.invalidMsg("列名ではありません", CsvErrorCodes.BAD_COLUMN_NAME)
        }
        return colNum(letters)
    }

    /** 列番号 → 列名。1 未満は !INVALID・16384 超は !RANGE。 */
    @JvmStatic
    fun numberToColumn(n: Long): String = try {
        numberToColumnImpl(n)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_NUMBER_TO_COLUMN, arrayOf<Any?>(n))
    }

    private fun numberToColumnImpl(n: Long): String = colName(n)

    /** セル番地（`B2`・`$B$2`・`$B2`・`B$2`）→ {列番号, 行番号}。 */
    @JvmStatic
    fun parseRef(ref: String): IntArray = try {
        parseRefImpl(ref)
    } catch (lookEx: IllegalArgumentException) {
        throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_PARSE_REF, arrayOf<Any?>(ref))
    }

    private fun parseRefImpl(ref: String): IntArray = refOf(ref)

    /** 列番号・行番号 → セル番地。absolute 0 `B2`・1 `$B$2`・2 `$B2`・3 `B$2`。 */
    @JvmStatic
    fun formatRef(col: Long, row: Long, absolute: Int): String {
        try {
            return formatRefImpl(col, row, absolute)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_FORMAT_REF, arrayOf<Any?>(col, row, absolute))
        }
    }

    private fun formatRefImpl(col: Long, row: Long, absolute: Int): String {
        if (absolute < 0 || absolute > 3) throw HikariKitError.invalidMsg("絶対参照の番号が不正です", ComErrorCodes.BAD_ENUM)
        val name = colName(col)
        if (row < 1) throw HikariKitError.invalidMsg("行番号は 1 以上です", CsvErrorCodes.BAD_ROW_NUMBER)
        if (row > Fmt.MAX_ROW) throw HikariKitError.range("行が 1048576 を超えています", CsvErrorCodes.ROW_BEYOND_LIMIT)
        val ca = if (absolute == 1 || absolute == 2) "$" else ""
        val ra = if (absolute == 1 || absolute == 3) "$" else ""
        return ca + name + ra + row
    }

    /** 範囲（`A1:C3`・1 つのセルも可）→ {左の列, 上の行, 右の列, 下の行}。逆向きは小さい順にそろえる。 */
    @JvmStatic
    fun parseRange(ref: String): IntArray {
        try {
            return parseRangeImpl(ref)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, CsvErrorCodes.LOOK_CELL_PARSE_RANGE, arrayOf<Any?>(ref))
        }
    }

    private fun parseRangeImpl(ref: String): IntArray {
        val colon = ref.indexOf(':')
        if (colon >= 0 && ref.indexOf(':', colon + 1) >= 0) throw HikariKitError.invalidMsg("範囲の書き方が不正です", CsvErrorCodes.BAD_RANGE)
        val a = if (colon >= 0) ref.substring(0, colon) else ref
        val b = if (colon >= 0) ref.substring(colon + 1) else ref
        val p = refOf(a)
        val q = refOf(b)
        return intArrayOf(minOf(p[0], q[0]), minOf(p[1], q[1]), maxOf(p[0], q[0]), maxOf(p[1], q[1]))
    }
}
