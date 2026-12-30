package com.mileagetechno.hikarikit.tsugo

import com.mileagetechno.hikarikit.ComErrorDetail

/** 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。 */
object Combination {
    private const val AMOUNT_MAX = 1000000000000000L
    private val MAX = Regex("[1-9][0-9]{0,2}")
    private val TOL = Regex("0|[1-9][0-9]{0,14}")
    private val LIMIT = Regex("[1-9][0-9]{0,11}")

    /**
     * amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
     * 見つからなければ空。spec は `max=5;tol=0;limit=1000000`（どれも省略できる）。
     *
     * @throws HikariKitTsugoException spec が不正、金額が 0〜10^15 の外のとき
     */
    fun find(amounts: List<Long>, target: Long, spec: String = ""): List<Int> {
        try {
            return findImpl(amounts, target, spec)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_COMBINATION_FIND, arrayOf<Any?>(amounts, target, spec))
        }
    }

    private fun findImpl(amounts: List<Long>, target: Long, spec: String): List<Int> {
        var mx = 5
        var tol = 0L
        var limit = 1000000L
        if (spec.isNotEmpty()) {
            var seenMax = false
            var seenTol = false
            var seenLimit = false
            for (part in spec.split(";")) {
                val i = part.indexOf('=')
                if (i < 0) throw HikariKitTsugoException("spec は 名前=値 を ; でつなぐ", TsugoErrorCodes.SPEC_SYNTAX)
                val name = part.substring(0, i)
                val v = part.substring(i + 1)
                if (name == "max" && !seenMax && MAX.matches(v)) {
                    seenMax = true
                    mx = v.toInt()
                } else if (name == "tol" && !seenTol && TOL.matches(v)) {
                    seenTol = true
                    tol = v.toLong()
                } else if (name == "limit" && !seenLimit && LIMIT.matches(v)) {
                    seenLimit = true
                    limit = v.toLong()
                } else {
                    throw HikariKitTsugoException("spec が不正です: $part", TsugoErrorCodes.BAD_FIND_SPEC)
                }
            }
            if (mx > 100) throw HikariKitTsugoException("max は 1〜100", TsugoErrorCodes.MAX_TOO_LARGE)
        }
        if (target < 0 || target > AMOUNT_MAX) throw HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AMOUNT_OUT_OF_RANGE)
        for (a in amounts) {
            if (a < 0 || a > AMOUNT_MAX) throw HikariKitTsugoException("金額は 0〜10^15", TsugoErrorCodes.AMOUNT_OUT_OF_RANGE)
        }
        val n = amounts.size
        var examined = 0L
        for (k in 1..Math.min(mx, n)) {
            val idx = IntArray(k) { it }
            while (true) {
                examined++
                var total = 0L
                for (i in idx) total += amounts[i]
                if (Math.abs(total - target) <= tol) return idx.map { it + 1 }
                if (examined >= limit) return emptyList()
                var p = k - 1
                while (p >= 0 && idx[p] == n - k + p) p--
                if (p < 0) break
                idx[p]++
                for (q in p + 1 until k) idx[q] = idx[q - 1] + 1
            }
        }
        return emptyList()
    }
}
