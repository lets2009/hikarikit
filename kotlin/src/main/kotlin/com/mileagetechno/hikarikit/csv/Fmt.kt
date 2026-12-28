package com.mileagetechno.hikarikit.csv

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** CSV の読み書きの共通部品（区切り・引用符・全体の読み取り）。標準ライブラリの csv も浮動小数点も使わない。 */
internal object Fmt {
    const val MAX_COL = 16384
    const val MAX_ROW = 1048576
    const val MAX_RECORDS = 1000000
    const val BOM = "﻿"

    /** 区切り delim の番号 → 区切りの文字（0 `,`・1 タブ・2 `;`・3 `|`）。それ以外は !INVALID。 */
    fun delim(d: Int): Char = when (d) {
        0 -> ','
        1 -> '\t'
        2 -> ';'
        3 -> '|'
        else -> throw HikariKitError.invalidMsg("区切りの番号が不正です", ComErrorCodes.BAD_ENUM)
    }

    fun digits(t: String): Boolean {
        if (t.isEmpty()) return false
        for (c in t) {
            if (c < '0' || c > '9') return false
        }
        return true
    }

    /** `-?[0-9]+(\.[0-9]+)?` の形か。 */
    fun isPlainNumber(s: String): Boolean {
        val t = if (s.startsWith("-")) s.substring(1) else s
        if (t.isEmpty()) return false
        val dot = t.indexOf('.')
        if (dot >= 0) return digits(t.substring(0, dot)) && digits(t.substring(dot + 1))
        return digits(t)
    }

    fun quote(s: String, d: Char, mode: Int): String {
        if (mode < 0 || mode > 2) throw HikariKitError.invalidMsg("引用の番号が不正です", ComErrorCodes.BAD_ENUM)
        var need = s.indexOf(d) >= 0 || s.indexOf('"') >= 0 || s.indexOf('\r') >= 0 || s.indexOf('\n') >= 0
        if (mode == 1) {
            need = true
        } else if (mode == 2) {
            need = need || !(s.isEmpty() || isPlainNumber(s))
        }
        return if (need) "\"" + s.replace("\"", "\"\"") + "\"" else s
    }

    /** text → 件（行）の並び。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。件数が 1,000,000 超は !RANGE。 */
    fun parseRecords(text: String, d: Char): List<List<String>> {
        val recs = ArrayList<List<String>>()
        var i = 0
        val n = text.length
        while (i < n) {
            val row = ArrayList<String>()
            while (true) {
                if (i < n && text[i] == '"') {
                    i++
                    val buf = StringBuilder()
                    while (true) {
                        if (i >= n) throw HikariKitError.parse("引用符が閉じていません", null, CsvErrorCodes.UNCLOSED_QUOTE)
                        val c = text[i]
                        if (c == '"') {
                            if (i + 1 < n && text[i + 1] == '"') {
                                buf.append('"')
                                i += 2
                                continue
                            }
                            i++
                            break
                        }
                        buf.append(c)
                        i++
                    }
                    row.add(buf.toString())
                    if (i < n && text[i] != d && text[i] != '\r' && text[i] != '\n') {
                        throw HikariKitError.parse("閉じ引用符のあとに余計な文字があります", null, CsvErrorCodes.TEXT_AFTER_QUOTE)
                    }
                } else {
                    var j = i
                    while (j < n && text[j] != d && text[j] != '\r' && text[j] != '\n') j++
                    row.add(text.substring(i, j))
                    i = j
                }
                if (i < n && text[i] == d) {
                    i++
                    if (i >= n) {
                        row.add("")
                        break
                    }
                    continue
                }
                break
            }
            recs.add(row)
            if (recs.size > MAX_RECORDS) throw HikariKitError.range("行が多すぎます", CsvErrorCodes.TOO_MANY_RECORDS)
            if (i < n) {
                if (text[i] == '\r') {
                    i += if (i + 1 < n && text[i + 1] == '\n') 2 else 1
                } else {
                    i++
                }
            }
        }
        return recs
    }

    fun sheetParse(text: String, delim: Int, bom: Boolean): List<List<String>> {
        val d = delim(delim)
        val t = if (bom && text.startsWith(BOM)) text.substring(1) else text
        return parseRecords(t, d)
    }
}
