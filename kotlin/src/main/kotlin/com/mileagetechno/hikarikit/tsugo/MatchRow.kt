package com.mileagetechno.hikarikit.tsugo

/**
 * 突合の結果の 1 行。[status]（[MATCH] など）、[left]・[right] の件番号（1 始まり。無い側は 0）、
 * 違った比べる項目の番号 [columns]（`,` でつないだもの。無ければ空）。
 */
data class MatchRow(val status: String, val left: Int, val right: Int, val columns: String) {
    /** 結果の表の 1 行（状態・左の件番号・右の件番号・違った列）。 */
    fun toList(): List<String> = listOf(status, left.toString(), right.toString(), columns)

    companion object {
        const val MATCH = "MATCH"
        const val DIFF = "DIFF"
        const val LEFT = "LEFT"
        const val RIGHT = "RIGHT"
        const val BAD = "BAD"
    }
}
