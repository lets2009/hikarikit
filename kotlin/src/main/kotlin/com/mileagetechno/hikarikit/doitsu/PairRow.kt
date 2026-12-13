package com.mileagetechno.hikarikit.doitsu

/** しきい値以上だった組。[a] < [b]（件番号。1 始まり）。[detail] は項目ごとの点（`列:点` を `,` でつなぐ。比べなかった項目は `列:-`）。 */
data class PairRow(val a: Int, val b: Int, val score: Int, val detail: String) {
    fun toList(): List<String> = listOf(a.toString(), b.toString(), score.toString(), detail)
}
