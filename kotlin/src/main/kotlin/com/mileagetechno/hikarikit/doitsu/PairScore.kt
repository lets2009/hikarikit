package com.mileagetechno.hikarikit.doitsu

/** 2 件の点数。[score] は 0〜100。項目ごとの点 [points] は spec の fields の順（比べなかった項目は null）。 */
data class PairScore(val score: Int, val columns: List<Int>, val points: List<Int?>) {
    /** 項目ごとの点を `列:点` を `,` でつないだ文字列にする（比べなかった項目は `列:-`）。 */
    fun detail(): String = Score.detail(columns, points)

    /** `点数|項目ごとの点`。 */
    override fun toString(): String = "$score|${detail()}"
}
