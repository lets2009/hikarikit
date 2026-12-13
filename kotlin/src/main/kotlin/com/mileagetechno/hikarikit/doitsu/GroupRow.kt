package com.mileagetechno.hikarikit.doitsu

/**
 * 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。相手が無いときは [partner]・[partnerScore] とも 0。
 * [cluster]・[representative] はまとまりの中で最も小さい件番号、[representativeScore] は代表との点数（代表自身は 100）。
 */
data class GroupRow(
    val index: Int,
    val cluster: Int,
    val representative: Int,
    val representativeScore: Int,
    val partner: Int,
    val partnerScore: Int,
) {
    fun toList(): List<String> =
        listOf(index, cluster, representative, representativeScore, partner, partnerScore).map { it.toString() }
}
