package com.mileagetechno.hikarikit.bizcore;

import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 小数の一覧・固定小数の計算の部品（集計・分析・階層・帳票の 8 モジュール stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
 *
 * <p>小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値は、いちばん桁数の多いものにそろえる（共通の桁数 S）。
 * 途中の計算は 64 ビットを超えてよい（{@link BigInteger}）。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
 * 答えと範囲だけを {@link #ck} で確かめる。
 */
public final class Scaled {
    private Scaled() {
    }

    public static final BigInteger I64 = Num.I64;
    /** 一覧の長さ・表の行数の上限 */
    public static final int N_MAX = 100000;
    /** 小数 1 つの数字の個数の上限 */
    public static final int DIG_TOTAL = 15;
    /** 小数点以下の桁数の上限 */
    public static final int DIG_FRAC = 9;
    /** 共通の桁数にそろえた値の絶対値の上限（これ未満） */
    public static final BigInteger SCALED_MAX = BigInteger.TEN.pow(15);

    /** 小数 1 つ（整数 m ＋ 小数点以下の桁数 sc）。 */
    public static final class Dec {
        public final BigInteger m;
        public final int sc;

        public Dec(BigInteger m, int sc) {
            this.m = m;
            this.sc = sc;
        }
    }

    /** 共通の桁数にそろえた小数の一覧。 */
    public static final class DList {
        public final List<BigInteger> xs;
        public final int s;

        public DList(List<BigInteger> xs, int s) {
            this.xs = xs;
            this.s = s;
        }
    }

    /** 答えの確かめ。|x| が 2^63−1 を超えたら RANGE（途中の値には使わない）。x を返す。 */
    public static BigInteger ck(BigInteger x) {
        return Num.checkBig(x);
    }

    private static boolean isDigit(char c) {
        return c >= '0' && c <= '9';
    }

    /** 小数の文字列 → (整数, 桁数)。形の誤りは INVALID、数字が 15 個・小数が 9 桁を超えれば RANGE。 */
    public static Dec parseDec(String s) {
        if (s == null) {
            throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
        }
        int i = 0;
        boolean neg = false;
        if (i < s.length() && s.charAt(i) == '-') {
            neg = true;
            i++;
        }
        int st = i;
        while (i < s.length() && isDigit(s.charAt(i))) {
            i++;
        }
        if (i == st) {
            throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
        }
        String ip = s.substring(st, i);
        String fp = "";
        if (i < s.length()) {
            if (s.charAt(i) != '.') {
                throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
            }
            i++;
            int fs = i;
            while (i < s.length() && isDigit(s.charAt(i))) {
                i++;
            }
            if (i == fs || i != s.length()) {
                throw HikariKitError.invalidMsg("小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
            }
            fp = s.substring(fs, i);
        }
        if (ip.length() + fp.length() > DIG_TOTAL || fp.length() > DIG_FRAC) {
            throw HikariKitError.range("小数の桁が多すぎます", BizcoreErrorCodes.DECIMAL_TOO_LONG);
        }
        BigInteger v = new BigInteger(ip + fp);
        return new Dec(neg ? v.negate() : v, fp.length());
    }

    /** spec の小数 → (整数, 桁数)。形・桁数の誤りは INVALID@名前。 */
    public static Dec sDec(Map<String, String> spec, String name) {
        try {
            return parseDec(spec.get(name));
        } catch (HikariKitError e) {
            throw HikariKitError.invalid(name, "小数の指定が不正です", BizcoreErrorCodes.BAD_DECIMAL_SPEC);
        }
    }

    /** 桁数 sc の整数 m を桁数 S（S &gt;= sc）にそろえる。絶対値が 10^15 以上なら RANGE。 */
    public static BigInteger rescale(BigInteger m, int sc, int s) {
        BigInteger x = m.multiply(BigInteger.TEN.pow(s - sc));
        if (x.abs().compareTo(SCALED_MAX) >= 0) {
            throw HikariKitError.range("値が大きすぎます", BizcoreErrorCodes.VALUE_TOO_LARGE);
        }
        return x;
    }

    /** 小数の文字列の一覧 → 共通の桁数にそろえた整数の一覧。空の一覧は ([], 0)。件数が nmax を超えれば RANGE。 */
    public static DList parseDlist(List<String> items, int nmax) {
        if (items.isEmpty()) {
            return new DList(new ArrayList<BigInteger>(), 0);
        }
        List<Dec> ps = new ArrayList<Dec>();
        for (String p : items) {
            ps.add(parseDec(p));
        }
        if (ps.size() > nmax) {
            throw HikariKitError.range("件数が多すぎます", BizcoreErrorCodes.TOO_MANY_ITEMS);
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

    public static DList parseDlist(List<String> items) {
        return parseDlist(items, N_MAX);
    }

    /** 桁数 S の整数の一覧を桁数 S2（&gt;= S）にそろえる。 */
    public static List<BigInteger> realign(List<BigInteger> xs, int s, int s2) {
        List<BigInteger> out = new ArrayList<BigInteger>();
        for (BigInteger x : xs) {
            out.add(rescale(x, s, s2));
        }
        return out;
    }

    /** 文字列の一覧の件数を確かめる（nmax を超えたら RANGE）。 */
    public static <T> List<T> needList(List<T> items, int nmax) {
        if (items.size() > nmax) {
            throw HikariKitError.range("件数が多すぎます", BizcoreErrorCodes.TOO_MANY_ITEMS);
        }
        return items;
    }

    public static <T> List<T> needList(List<T> items) {
        return needList(items, N_MAX);
    }

    /** 表の行数を確かめる（nmax を超えたら RANGE）。 */
    public static <T> List<T> needRows(List<T> rows, int nmax) {
        if (rows.size() > nmax) {
            throw HikariKitError.range("行が多すぎます", BizcoreErrorCodes.TOO_MANY_ROWS);
        }
        return rows;
    }

    public static <T> List<T> needRows(List<T> rows) {
        return needRows(rows, N_MAX);
    }

    /** (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）。 */
    public static String fmtDec(BigInteger m, int sc) {
        boolean neg = m.signum() < 0;
        BigInteger a = neg ? m.negate() : m;
        String body = a.toString();
        if (sc > 0) {
            StringBuilder sb = new StringBuilder();
            for (int k = body.length(); k < sc + 1; k++) {
                sb.append('0');
            }
            sb.append(body);
            body = sb.toString();
            body = body.substring(0, body.length() - sc) + "." + body.substring(body.length() - sc);
        }
        return neg ? "-" + body : body; // neg なら m は 0 でない
    }

    /** 答えの書き出し。|m| が 2^63−1 を超えたら RANGE。 */
    public static String fmtAns(BigInteger m, int sc) {
        return fmtDec(ck(m), sc);
    }

    /** 端数処理の番号 0〜3（外は INVALID）。 */
    public static int pMode(int mode) {
        return Num.checkRoundMode(mode, false);
    }

    /** 小数点以下の桁数 0〜9（外は INVALID）。 */
    public static int pDigits(int d) {
        if (d < 0 || d > DIG_FRAC) {
            throw HikariKitError.invalidMsg("桁数が 0〜9 ではありません", BizcoreErrorCodes.BAD_DIGITS);
        }
        return d;
    }

    /** num ÷ den × 10^e（den &gt; 0。e は負でもよい）を端数処理した整数（答えの確かめなし）。 */
    public static BigInteger divRoundNock(BigInteger num, BigInteger den, int e, int mode) {
        if (e >= 0) {
            return Num.roundDiv(num.multiply(BigInteger.TEN.pow(e)), den, mode);
        }
        return Num.roundDiv(num, den.multiply(BigInteger.TEN.pow(-e)), mode);
    }

    /** num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ RANGE。 */
    public static BigInteger divRound(BigInteger num, BigInteger den, int e, int mode) {
        return ck(divRoundNock(num, den, e, mode));
    }

    /** 値 num ÷ (den × 10^sFrom)（den &gt; 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。 */
    public static BigInteger scaledDiv(BigInteger num, BigInteger den, int sFrom, int d, int mode) {
        return divRound(num, den, d - sFrom, mode);
    }

    /**
     * sqrt(W/D) × 10^e（W &gt;= 0, D &gt; 0, e &gt;= 0）を端数処理した整数。浮動小数点を使わず、整数の平方根で正確に。
     * 答えが 64 ビットに入らなければ RANGE。
     */
    public static BigInteger sqrtRatioRound(BigInteger w, BigInteger d, int e, int mode) {
        BigInteger x = w.multiply(BigInteger.TEN.pow(2 * e));
        BigInteger r = Num.isqrt(x.divide(d));
        if (mode == 0) {
            return ck(r);
        }
        boolean exact = r.multiply(r).multiply(d).equals(x);
        if (mode == 2) {
            return ck(exact ? r : r.add(BigInteger.ONE));
        }
        BigInteger lhs = x.multiply(BigInteger.valueOf(4));
        BigInteger t = r.multiply(BigInteger.valueOf(2)).add(BigInteger.ONE);
        BigInteger rhs = d.multiply(t).multiply(t);
        int c = lhs.compareTo(rhs);
        boolean up;
        if (mode == 1) {
            up = c >= 0;
        } else {
            up = c > 0 || (c == 0 && r.testBit(0));
        }
        return ck(up ? r.add(BigInteger.ONE) : r);
    }

    /** 10^k（k は 0〜18。外は RANGE）。 */
    public static BigInteger pow10(int k) {
        if (k < 0 || k > 18) {
            throw HikariKitError.range("桁が大きすぎます");
        }
        return BigInteger.TEN.pow(k);
    }
}
