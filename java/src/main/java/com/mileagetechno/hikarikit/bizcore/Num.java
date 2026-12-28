package com.mileagetechno.hikarikit.bizcore;

import java.math.BigInteger;

import com.mileagetechno.hikarikit.ComErrorCodes;

/**
 * 整数の部品: 64 ビットの範囲・ASCII の整数の読み取り・端数処理・muldiv（docs/boundary-rules.md §2・§3）。
 *
 * <p>端数処理の番号: 0 切り捨て・1 四捨五入（半分は 0 から遠い方）・2 切り上げ・3 銀行型（半分は偶数へ）・4 五捨六入（半分は 0 に近い方）。
 * 負の数は 0 を中心に対称（絶対値で処理して符号を戻す）。
 *
 * <p>途中の値が 64 ビットを超える計算は {@link BigInteger} で行う（答えが 64 ビットに入るなら答えを返す）。
 */
public final class Num {
    private Num() {
    }

    public static final BigInteger I64 = BigInteger.valueOf(Long.MAX_VALUE);
    public static final BigInteger NEG_I64 = I64.negate();
    public static final int ROUND_DOWN = 0;
    public static final int HALF_UP = 1;
    public static final int ROUND_UP = 2;
    public static final int HALF_EVEN = 3;
    public static final int HALF_DOWN = 4;

    private static final BigInteger TWO = BigInteger.valueOf(2);

    public static BigInteger big(long v) {
        return BigInteger.valueOf(v);
    }

    /** 10^k。 */
    public static BigInteger pow10(int k) {
        return BigInteger.TEN.pow(k);
    }

    /** 空でなく、ASCII の 0〜9 だけか。 */
    public static boolean isAsciiDigits(String s) {
        if (s == null || s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** |x| が 2^63−1 を超えたら RANGE。x を返す（BigInteger のまま）。 */
    public static BigInteger checkBig(BigInteger x) {
        if (x.compareTo(I64) > 0 || x.compareTo(NEG_I64) < 0) {
            throw HikariKitError.range("64 ビットの整数に入りません", BizcoreErrorCodes.INT64_OVERFLOW);
        }
        return x;
    }

    /** |x| が 2^63−1 を超えたら RANGE。long にして返す。 */
    public static long checkI64(BigInteger x) {
        return checkBig(x).longValue();
    }

    /** 床の割り算（Python の //）。d &gt; 0 でも負でもよい。 */
    public static BigInteger floorDiv(BigInteger a, BigInteger d) {
        BigInteger[] qr = a.divideAndRemainder(d);
        if (qr[1].signum() != 0 && (qr[1].signum() != d.signum())) {
            return qr[0].subtract(BigInteger.ONE);
        }
        return qr[0];
    }

    /** long の引数の −2^63 はどの関数でも受けない（INVALID）。 */
    public static long checkLongArg(long x) {
        if (x == Long.MIN_VALUE) {
            throw HikariKitError.invalidMsg("64 ビットの最小値は受けません", ComErrorCodes.INT64_MIN);
        }
        return x;
    }

    /** 端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ INVALID。 */
    public static int checkRoundMode(int mode, boolean allowHalfDown) {
        if (mode < 0 || mode > (allowHalfDown ? 4 : 3)) {
            throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        return mode;
    }

    public static int checkRoundMode(int mode) {
        return checkRoundMode(mode, false);
    }

    /** n ÷ d（d &gt; 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す。 */
    public static BigInteger roundDiv(BigInteger n, BigInteger d, int mode) {
        if (d.signum() <= 0) {
            throw HikariKitError.invalidMsg("割る数が 0 以下です", BizcoreErrorCodes.BAD_DIVISOR);
        }
        if (mode < 0 || mode > 4) {
            throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        boolean neg = n.signum() < 0;
        BigInteger a = neg ? n.negate() : n;
        BigInteger[] qr = a.divideAndRemainder(d);
        BigInteger q = qr[0];
        BigInteger r = qr[1];
        boolean up;
        if (r.signum() == 0 || mode == ROUND_DOWN) {
            up = false;
        } else if (mode == ROUND_UP) {
            up = true;
        } else {
            BigInteger twice = r.multiply(TWO);
            int c = twice.compareTo(d);
            if (c != 0) {
                up = c > 0;
            } else if (mode == HALF_UP) {
                up = true;
            } else if (mode == HALF_EVEN) {
                up = q.testBit(0);
            } else {
                up = false;
            }
        }
        BigInteger v = up ? q.add(BigInteger.ONE) : q;
        return neg ? v.negate() : v;
    }

    /** n ÷ d（d &gt; 0）を端数処理した整数（long 版）。 */
    public static long roundDiv(long n, long d, int mode) {
        if (n == Long.MIN_VALUE || d <= 0) {
            return roundDiv(big(n), big(d), mode).longValue();
        }
        if (mode < 0 || mode > 4) {
            throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        boolean neg = n < 0;
        long a = neg ? -n : n;
        long q = a / d;
        long r = a % d;
        boolean up;
        if (r == 0 || mode == ROUND_DOWN) {
            up = false;
        } else if (mode == ROUND_UP) {
            up = true;
        } else {
            // 2r と d の比べ（2r があふれないように r と d − r を比べる）
            long rest = d - r;
            if (r != rest) {
                up = r > rest;
            } else if (mode == HALF_UP) {
                up = true;
            } else if (mode == HALF_EVEN) {
                up = (q & 1) == 1;
            } else {
                up = false;
            }
        }
        long v = up ? q + 1 : q;
        return neg ? -v : v;
    }

    /** a × b ÷ c（c &gt; 0）を端数処理した整数。答えの絶対値が limit を超えたら RANGE。 */
    public static long muldiv(long a, long b, long c, int mode, long limit) {
        BigInteger v = roundDiv(big(a).multiply(big(b)), big(c), mode);
        if (v.compareTo(big(limit)) > 0 || v.compareTo(big(limit).negate()) < 0) {
            throw HikariKitError.range("答えが範囲に入りません", BizcoreErrorCodes.ANSWER_OUT_OF_RANGE);
        }
        return v.longValue();
    }

    /** a × b ÷ c（c &gt; 0）を端数処理した整数。答えが 64 ビットに入らなければ RANGE。 */
    public static long muldiv(long a, long b, long c, int mode) {
        return muldiv(a, b, c, mode, Long.MAX_VALUE);
    }

    /** n（0 以上）の平方根の整数部（ニュートン法）。 */
    public static BigInteger isqrt(BigInteger n) {
        if (n.signum() < 0) {
            throw HikariKitError.invalidMsg("負の数の平方根です", BizcoreErrorCodes.NEGATIVE_SQRT);
        }
        if (n.signum() == 0) {
            return BigInteger.ZERO;
        }
        BigInteger x = BigInteger.ONE.shiftLeft((n.bitLength() + 1) / 2);
        while (true) {
            BigInteger y = x.add(n.divide(x)).shiftRight(1);
            if (y.compareTo(x) >= 0) {
                return x;
            }
            x = y;
        }
    }

    /** 整数の形 {@code -?[0-9]+}（ASCII だけ）か。 */
    public static boolean isIntShape(String s) {
        if (s == null) {
            return false;
        }
        int st = s.startsWith("-") ? 1 : 0;
        if (s.length() == st) {
            return false;
        }
        for (int i = st; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /**
     * 文字列の中の整数（spec・表の欄など）。形は {@code -?[0-9]+}（ASCII だけ。{@code +}・空白・全角は不可）で 18 桁まで。
     * 形の誤り・18 桁を超える・lo 未満は INVALID@where。hi を超えると INVALID@where（rangeIsError なら RANGE）。
     */
    public static long parseAsciiInt(String s, Long lo, Long hi, String where, boolean rangeIsError) {
        if (!isIntShape(s) || (s.startsWith("-") ? s.length() - 1 : s.length()) > 18) {
            throw HikariKitError.invalid(where, "整数ではありません", BizcoreErrorCodes.NOT_INTEGER);
        }
        long v = Long.parseLong(s);
        if (lo != null && v < lo.longValue()) {
            throw HikariKitError.invalid(where, "範囲の外です", BizcoreErrorCodes.INTEGER_NOT_ALLOWED);
        }
        if (hi != null && v > hi.longValue()) {
            if (rangeIsError) {
                throw HikariKitError.range("範囲の外です", BizcoreErrorCodes.INTEGER_TOO_LARGE);
            }
            throw HikariKitError.invalid(where, "範囲の外です", BizcoreErrorCodes.INTEGER_NOT_ALLOWED);
        }
        return v;
    }

    public static long parseAsciiInt(String s, Long lo, Long hi, String where) {
        return parseAsciiInt(s, lo, hi, where, false);
    }

    public static long parseAsciiInt(String s, String where) {
        return parseAsciiInt(s, null, null, where, false);
    }

    // ---- Group A の bizcore の名前（上の名前の別名・追加）
    public static final long INT64_MAX = Long.MAX_VALUE;
    public static final long INT64_MIN = Long.MIN_VALUE;
    public static final int INT32_MAX = Integer.MAX_VALUE;
    public static final int INT32_MIN = Integer.MIN_VALUE;
    public static final BigInteger BIG_I64_MAX = I64;
    public static final BigInteger BIG_I64_MIN_NEG = NEG_I64;

    public static BigInteger roundDiv(BigInteger n, long d, int mode) {
        return roundDiv(n, BigInteger.valueOf(d), mode);
    }

    /** a × b ÷ c（c &gt; 0。多倍長の引数）を端数処理した整数。答えの絶対値が limit を超えたら RANGE。 */
    public static long muldiv(BigInteger a, BigInteger b, BigInteger c, int mode, long limit) {
        BigInteger r = roundDiv(a.multiply(b), c, mode);
        BigInteger lim = BigInteger.valueOf(limit);
        if (r.compareTo(lim) > 0 || r.compareTo(lim.negate()) < 0) {
            throw HikariKitError.range("答えが範囲に入りません", BizcoreErrorCodes.ANSWER_OUT_OF_RANGE);
        }
        return r.longValue();
    }

    public static long isqrt(long n) {
        return isqrt(BigInteger.valueOf(n)).longValue();
    }
}
