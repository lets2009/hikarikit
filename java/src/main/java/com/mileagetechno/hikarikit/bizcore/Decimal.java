package com.mileagetechno.hikarikit.bizcore;

import java.math.BigInteger;

/**
 * 小数の文字列（{@code 12.345}・{@code -0.5}）の読み書き。値は 10^scale 倍の整数で持つ（浮動小数点を使わない）。
 * 書き方は {@code -?[0-9]+(\.[0-9]+)?}（ASCII の数字だけ。{@code +}・{@code .5}・{@code 5.}・指数・全角・桁区切りは不可）。
 */
public final class Decimal {
    private Decimal() {
    }

    /** 小数の読み取り結果（符号つきの整数と、小数点以下の桁数）。 */
    public static final class Parts {
        public final BigInteger value;
        public final int scale;

        Parts(BigInteger value, int scale) {
            this.value = value;
            this.scale = scale;
        }
    }

    private static boolean shapeOk(String s, int[] pos) {
        // pos: {符号の長さ, 整数部の終わり, 小数部の始まり（無ければ -1）}
        if (s == null) {
            return false;
        }
        int i = s.startsWith("-") ? 1 : 0;
        int j = i;
        while (j < s.length() && s.charAt(j) >= '0' && s.charAt(j) <= '9') {
            j++;
        }
        if (j == i) {
            return false;
        }
        pos[0] = i;
        pos[1] = j;
        if (j == s.length()) {
            pos[2] = -1;
            return true;
        }
        if (s.charAt(j) != '.') {
            return false;
        }
        int k = j + 1;
        int e = k;
        while (e < s.length() && s.charAt(e) >= '0' && s.charAt(e) <= '9') {
            e++;
        }
        if (e == k || e != s.length()) {
            return false;
        }
        pos[2] = k;
        return true;
    }

    /** 小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID@where。 */
    public static Parts parseDecimalParts(String s, String where) {
        int[] pos = new int[3];
        if (!shapeOk(s, pos)) {
            throw HikariKitError.invalid(where, "小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
        }
        String ip = s.substring(pos[0], pos[1]);
        String fp = pos[2] < 0 ? "" : s.substring(pos[2]);
        BigInteger v = new BigInteger(ip + fp);
        return new Parts(pos[0] == 1 ? v.negate() : v, fp.length());
    }

    /**
     * 小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
     * 整数部（先頭の 0 を除く）が maxIntDigits（null なら無制限）桁を超えるときは !INVALID@where。
     */
    public static BigInteger parseDecimalBig(String s, int scale, boolean allowNeg, String where, Integer maxIntDigits) {
        int[] pos = new int[3];
        if (!shapeOk(s, pos) || (pos[0] == 1 && !allowNeg)) {
            throw HikariKitError.invalid(where, "小数ではありません", BizcoreErrorCodes.NOT_DECIMAL);
        }
        String ip = s.substring(pos[0], pos[1]);
        String fp = pos[2] < 0 ? "" : s.substring(pos[2]);
        if (fp.length() > scale) {
            throw HikariKitError.invalid(where, "小数点以下の桁が多すぎます", BizcoreErrorCodes.TOO_MANY_DECIMALS);
        }
        if (maxIntDigits != null) {
            int z = 0;
            while (z < ip.length() && ip.charAt(z) == '0') {
                z++;
            }
            if (ip.length() - z > maxIntDigits.intValue()) {
                throw HikariKitError.invalid(where, "桁が多すぎます", BizcoreErrorCodes.TOO_MANY_INT_DIGITS);
            }
        }
        StringBuilder sb = new StringBuilder(ip).append(fp);
        for (int i = fp.length(); i < scale; i++) {
            sb.append('0');
        }
        BigInteger v = new BigInteger(sb.toString());
        return pos[0] == 1 ? v.negate() : v;
    }

    /**
     * 小数の文字列を 10^scale 倍の整数（64 ビット）にする。64 ビットに入らなければ !RANGE
     * （Python 版は整数に上限が無い。上限のある呼び出し側は {@link #parseDecimalBig} を使って自分で確かめる）。
     */
    public static long parseDecimal(String s, int scale, boolean allowNeg, String where, Integer maxIntDigits) {
        return Num.checkI64(parseDecimalBig(s, scale, allowNeg, where, maxIntDigits));
    }

    public static long parseDecimal(String s, int scale, boolean allowNeg, String where) {
        return parseDecimal(s, scale, allowNeg, where, null);
    }

    /** 10^scale 倍の整数 v を小数の文字列にする。trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。 */
    public static String formatDecimal(BigInteger v, int scale, boolean trim) {
        boolean neg = v.signum() < 0;
        BigInteger a = v.abs();
        String s;
        if (scale <= 0) {
            s = a.toString();
        } else {
            BigInteger[] qr = a.divideAndRemainder(BigInteger.TEN.pow(scale));
            StringBuilder f = new StringBuilder(qr[1].toString());
            while (f.length() < scale) {
                f.insert(0, '0');
            }
            String fs = f.toString();
            if (trim) {
                int e = fs.length();
                while (e > 0 && fs.charAt(e - 1) == '0') {
                    e--;
                }
                fs = fs.substring(0, e);
            }
            s = qr[0].toString() + (fs.isEmpty() ? "" : "." + fs);
        }
        return neg ? "-" + s : s; // neg なら v は 0 でない（0 は符号を付けない）
    }

    public static String formatDecimal(BigInteger v, int scale) {
        return formatDecimal(v, scale, false);
    }

    public static String formatDecimal(long v, int scale, boolean trim) {
        return formatDecimal(BigInteger.valueOf(v), scale, trim);
    }

    public static String formatDecimal(long v, int scale) {
        return formatDecimal(BigInteger.valueOf(v), scale, false);
    }
}
