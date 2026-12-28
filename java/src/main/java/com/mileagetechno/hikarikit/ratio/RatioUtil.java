package com.mileagetechno.hikarikit.ratio;

import static com.mileagetechno.hikarikit.bizcore.Scaled.divRound;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;

/** ratio モジュール内の共通の部品（同じパッケージの中だけで使う）。 */
final class RatioUtil {
    private RatioUtil() {
    }

    /**
     * (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
     * 途中（mn × factor × 10^(d+sd−sn)）は 64 ビットを超えてよい（最大で約 10^36）。
     */
    static BigInteger decRatio(BigInteger mn, int sn, BigInteger md, int sd, long factor, int d, int mode) {
        BigInteger num = mn.multiply(BigInteger.valueOf(factor));
        BigInteger den = md;
        if (den.signum() < 0) {
            num = num.negate();
            den = den.negate();
        }
        return divRound(num, den, d + sd - sn, mode);
    }

    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    static DList colDec(List<List<String>> rows, int c) {
        List<Dec> ps = new ArrayList<Dec>();
        for (List<String> r : rows) {
            if (r.size() <= c) {
                throw HikariKitError.invalidMsg("行の列が足りません", RatioErrorCodes.ROW_TOO_SHORT);
            }
            ps.add(parseDec(r.get(c)));
        }
        if (ps.isEmpty()) {
            return new DList(new ArrayList<BigInteger>(), 0);
        }
        int s = 0;
        for (Dec p : ps) {
            s = Math.max(s, p.sc);
        }
        List<BigInteger> out = new ArrayList<BigInteger>();
        for (Dec p : ps) {
            out.add(rescale(p.m, p.sc, s));
        }
        return new DList(out, s);
    }

    static int needFlag(int v) {
        if (v < 0 || v > 1) {
            throw HikariKitError.invalidMsg("0 か 1 です", ComErrorCodes.BAD_ENUM);
        }
        return v;
    }

    static BigInteger sum(List<BigInteger> xs) {
        BigInteger t = BigInteger.ZERO;
        for (BigInteger x : xs) {
            t = t.add(x);
        }
        return t;
    }
}
