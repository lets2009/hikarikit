package com.mileagetechno.hikarikit.aggregate

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.DList
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.rescale
import com.mileagetechno.hikarikit.datescalc.DateCore
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes
import java.math.BigInteger

/** aggregate モジュール内の共通の部品（同じパッケージの中だけで使う）。 */
internal object AggUtil {
    /** 文字列をコードポイント順に比べる（Python の文字列の比べと同じ）。 */
    @JvmField
    val CODEPOINT: Comparator<String> = Comparator { a, b ->
        var i = 0
        var j = 0
        var res = 0
        var done = false
        while (i < a.length && j < b.length) {
            val ca = a.codePointAt(i)
            val cb = b.codePointAt(j)
            if (ca != cb) {
                res = if (ca < cb) -1 else 1
                done = true
                break
            }
            i += Character.charCount(ca)
            j += Character.charCount(cb)
        }
        if (done) res else (a.length - i).compareTo(b.length - j)
    }

    @JvmStatic
    fun sortedCp(keys: Collection<String>): List<String> {
        val l = ArrayList(keys)
        l.sortWith(CODEPOINT)
        return l
    }

    private fun dig(s: String, from: Int, to: Int): Boolean {
        for (i in from until to) {
            val c = s[i]
            if (c < '0' || c > '9') return false
        }
        return true
    }

    /** YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
    @JvmStatic
    fun pdate(s: String): Int {
        if (s.length != 10 || s[4] != '-' || s[7] != '-' || !dig(s, 0, 4) || !dig(s, 5, 7) || !dig(s, 8, 10)) {
            throw HikariKitError.invalidMsg("日付の形が不正です", DatesCalcErrorCodes.DATE_FORMAT)
        }
        val y = s.substring(0, 4).toInt()
        val m = s.substring(5, 7).toInt()
        val d = s.substring(8, 10).toInt()
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > DateCore.dim(y, m)) {
            throw HikariKitError.invalidMsg("存在しない日付です", ComErrorCodes.NO_SUCH_DATE)
        }
        return DateCore.toOrd(y, m, d)
    }

    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    @JvmStatic
    fun colDec(rows: List<List<String>>, c: Int): DList {
        val ps = ArrayList<Dec>()
        for (r in rows) {
            if (r.size <= c) throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT)
            ps.add(parseDec(r[c]))
        }
        if (ps.isEmpty()) return DList(ArrayList(), 0)
        var s = 0
        for (p in ps) s = maxOf(s, p.sc)
        val out = ArrayList<BigInteger>()
        for (p in ps) out.add(rescale(p.m, p.sc, s))
        return DList(out, s)
    }
}
