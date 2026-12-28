package com.mileagetechno.hikarikit.aggregate;

import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Collection;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

/** aggregate モジュール内の共通の部品（同じパッケージの中だけで使う）。 */
final class AggUtil {
    private AggUtil() {
    }

    /** 文字列をコードポイント順に比べる（Python の文字列の比べと同じ）。 */
    static final Comparator<String> CODEPOINT = new Comparator<String>() {
        @Override
        public int compare(String a, String b) {
            int i = 0;
            int j = 0;
            while (i < a.length() && j < b.length()) {
                int ca = a.codePointAt(i);
                int cb = b.codePointAt(j);
                if (ca != cb) {
                    return ca < cb ? -1 : 1;
                }
                i += Character.charCount(ca);
                j += Character.charCount(cb);
            }
            return Integer.compare(a.length() - i, b.length() - j);
        }
    };

    static List<String> sortedCp(Collection<String> keys) {
        List<String> l = new ArrayList<String>(keys);
        Collections.sort(l, CODEPOINT);
        return l;
    }

    private static boolean dig(String s, int from, int to) {
        for (int i = from; i < to; i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は INVALID。 */
    static int pdate(String s) {
        if (s == null || s.length() != 10 || s.charAt(4) != '-' || s.charAt(7) != '-' || !dig(s, 0, 4) || !dig(s, 5, 7)
                || !dig(s, 8, 10)) {
            throw HikariKitError.invalidMsg("日付の形が不正です", DatesCalcErrorCodes.DATE_FORMAT);
        }
        int y = Integer.parseInt(s.substring(0, 4));
        int m = Integer.parseInt(s.substring(5, 7));
        int d = Integer.parseInt(s.substring(8, 10));
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > DateCore.dim(y, m)) {
            throw HikariKitError.invalidMsg("存在しない日付です", ComErrorCodes.NO_SUCH_DATE);
        }
        return DateCore.toOrd(y, m, d);
    }

    /** 表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ INVALID。 */
    static DList colDec(List<List<String>> rows, int c) {
        List<Dec> ps = new ArrayList<Dec>();
        for (List<String> r : rows) {
            if (r.size() <= c) {
                throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT);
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
}
