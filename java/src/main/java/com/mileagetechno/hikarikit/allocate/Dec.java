package com.mileagetechno.hikarikit.allocate;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.Decimal;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;

/** allocate の内部部品: 小数の文字列の読み取り・書き出しと、引数の確かめ（docs/allocate-design.md の 0）。公開しない。 */
final class Dec {
    private Dec() {
    }

    /** 金額（円）の絶対値はこの値未満。 */
    static final BigInteger AMOUNT_LIMIT = BigInteger.TEN.pow(15);
    /** 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満。 */
    static final BigInteger FIXED_LIMIT = BigInteger.TEN.pow(18);
    /** 一覧・表の行数の上限。 */
    static final int LIST_MAX = 1000;

    /** 小数の文字列を読んだ結果（符号つきの整数と、小数点以下の桁数）。 */
    static final class Dv {
        final BigInteger v;
        final int frac;

        Dv(BigInteger v, int frac) {
            this.v = v;
            this.frac = frac;
        }
    }

    static BigInteger p10(int k) {
        return Num.pow10(k);
    }

    /** 列挙の番号（0〜n−1）。外は INVALID。 */
    static void checkEnum(int v, int n) {
        if (v < 0 || v >= n) {
            throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** long の一覧の要素の −2^63 は INVALID。 */
    static void checkLongs(List<Long> xs) {
        for (Long x : xs) {
            Num.checkLongArg(x.longValue());
        }
    }

    /** 一覧・表の件数の上限（1000）。超えたら RANGE。 */
    static void needItems(List<?> xs) {
        if (xs.size() > LIST_MAX) {
            throw HikariKitError.range("件数が多すぎます（" + LIST_MAX + " 件まで）", BizcoreErrorCodes.TOO_MANY_ITEMS);
        }
    }

    /** 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは INVALID、桁数（先頭の 0 も数える）の上限超過は RANGE。 */
    static Dv parseDec(String s, int maxDigits, int maxFrac) {
        Decimal.Parts p = Decimal.parseDecimalParts(s, null);
        int digits = s.length() - (s.startsWith("-") ? 1 : 0) - (s.indexOf('.') >= 0 ? 1 : 0);
        if (p.scale > maxFrac || digits > maxDigits) {
            throw HikariKitError.range("桁数が多すぎます", BizcoreErrorCodes.DECIMAL_TOO_LONG);
        }
        return new Dv(p.value, p.scale);
    }

    static Dv parseDec(String s) {
        return parseDec(s, 18, 9);
    }

    static List<Dv> parseDecList(List<String> items, int maxDigits, int maxFrac) {
        needItems(items);
        List<Dv> out = new ArrayList<Dv>();
        for (String x : items) {
            out.add(parseDec(x, maxDigits, maxFrac));
        }
        return out;
    }

    /** 金額（円）の絶対値が 10^15 未満か。外は RANGE。 */
    static BigInteger amountOk(BigInteger a) {
        if (a.abs().compareTo(AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("金額が範囲の外です", AllocateErrorCodes.AMOUNT_OUT_OF_RANGE);
        }
        return a;
    }

    /** 整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は RANGE）。 */
    static String fmtDecChecked(BigInteger u, int scale) {
        if (u.abs().compareTo(FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("結果が範囲の外です", AllocateErrorCodes.RESULT_OUT_OF_RANGE);
        }
        return Decimal.formatDecimal(u, scale);
    }

    static BigInteger sum(List<Long> xs) {
        BigInteger s = BigInteger.ZERO;
        for (Long x : xs) {
            s = s.add(BigInteger.valueOf(x.longValue()));
        }
        return s;
    }

    static BigInteger sumBig(List<BigInteger> xs) {
        BigInteger s = BigInteger.ZERO;
        for (BigInteger x : xs) {
            s = s.add(x);
        }
        return s;
    }
}
