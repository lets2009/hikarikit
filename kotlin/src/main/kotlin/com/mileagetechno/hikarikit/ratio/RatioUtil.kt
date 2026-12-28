package com.mileagetechno.hikarikit.ratio

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError
import com.mileagetechno.hikarikit.bizcore.Scaled.DList
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec
import com.mileagetechno.hikarikit.bizcore.Scaled.divRound
import com.mileagetechno.hikarikit.bizcore.Scaled.parseDec
import com.mileagetechno.hikarikit.bizcore.Scaled.rescale
import java.math.BigInteger

/** ratio モジュール内の共通の部品（同じパッケージの中だけで使う）。 */
internal object RatioUtil {
    /** (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。 */
    @JvmStatic
    fun decRatio(mn: BigInteger, sn: Int, md: BigInteger, sd: Int, factor: Long, d: Int, mode: Int): BigInteger {
        var num = mn.multiply(BigInteger.valueOf(factor))
        var den = md
        if (den.signum() < 0) {
            num = num.negate()
            den = den.negate()
        }
        return divRound(num, den, d + sd - sn, mode)
    }

    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    @JvmStatic
    fun colDec(rows: List<List<String>>, c: Int): DList {
        val ps = ArrayList<Dec>()
        for (r in rows) {
            if (r.size <= c) throw HikariKitError.invalidMsg("行の列が足りません", RatioErrorCodes.ROW_TOO_SHORT)
            ps.add(parseDec(r[c]))
        }
        if (ps.isEmpty()) return DList(ArrayList(), 0)
        var s = 0
        for (p in ps) s = maxOf(s, p.sc)
        val out = ArrayList<BigInteger>()
        for (p in ps) out.add(rescale(p.m, p.sc, s))
        return DList(out, s)
    }

    @JvmStatic
    fun needFlag(v: Int): Int {
        if (v < 0 || v > 1) throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM)
        return v
    }

    @JvmStatic
    fun sum(xs: List<BigInteger>): BigInteger {
        var t = BigInteger.ZERO
        for (x in xs) t = t.add(x)
        return t
    }
}
