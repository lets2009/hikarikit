package com.mileagetechno.hikarikit.migrate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_DIGITS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;

/** 項目の値の変換: 空・真偽・数のゆれの読み取り、桁数・文字数・型の範囲への収め方、文字列の切り出し（関数 id {@code migrate.value.*}）。 */
public final class MigrateValue {
    private MigrateValue() {
    }

    private static void needMode4(int m) {
        if (m < 0 || m > 3) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** 空のゆれ（空・NULL・-・n/a など）かどうか調べる。 */
    public static boolean isBlank(String t) {
        return MigrateCore.isBlank(t);
    }

    /** 真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれなら null。 */
    public static Boolean parseBool(String t) {
        try {
            return implParseBool(t);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PARSE_BOOL, new Object[] {t});
        }
    }

    private static Boolean implParseBool(String t) {
        return MigrateCore.parseBool(t);
    }

    /** 数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 末尾の 0 を落とす。 */
    public static String parseNumber(String t, int mode) {
        try {
            return implParseNumber(t, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PARSE_NUMBER, new Object[] {t, mode});
        }
    }

    private static String implParseNumber(String t, int mode) {
        if (mode < 0 || mode > 2) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        MigrateCore.Dec d = MigrateCore.readNumber(t, mode);
        return MigrateCore.fmtDec(d.v, d.s);
    }

    /** 小数点以下の桁数をそろえる（端数処理を選ぶ）。 */
    public static String setScale(String t, int scale, int mode) {
        try {
            return implSetScale(t, scale, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SET_SCALE, new Object[] {t, scale, mode});
        }
    }

    private static String implSetScale(String t, int scale, int mode) {
        if (scale < 0 || scale > 18) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        needMode4(mode);
        MigrateCore.Dec d = MigrateCore.readNumber(t, 0);
        BigInteger r = MigrateCore.rescale(d.v, d.s, scale, mode);
        if (MigrateCore.ndigits(r) > MAX_DIGITS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.NUMBER_TOO_LONG);
        }
        return MigrateCore.fmtDec(r, scale);
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）。 */
    public static String fitDecimal(String t, int prec, int scale, int mode) {
        try {
            return implFitDecimal(t, prec, scale, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_DECIMAL, new Object[] {t, prec, scale, mode});
        }
    }

    private static String implFitDecimal(String t, int prec, int scale, int mode) {
        if (prec < 1 || prec > MAX_DIGITS || scale < 0 || scale > prec) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        needMode4(mode);
        MigrateCore.Dec d = MigrateCore.readNumber(t, 0);
        BigInteger r = MigrateCore.rescale(d.v, d.s, scale, mode);
        // 整数部の桁数（整数部が 0 なら 0 桁）が prec − scale を超えたら範囲外
        BigInteger ip = r.abs().divide(BigInteger.TEN.pow(scale));
        int len = ip.signum() == 0 ? 0 : ip.toString().length();
        if (len > prec - scale) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.DECIMAL_OVERFLOW);
        }
        return MigrateCore.fmtDec(r, scale);
    }

    /** 整数の型（8・16・32・64 ビット）に収まるか確かめる。 */
    public static String fitInt(String t, int bits, boolean signed) {
        try {
            return implFitInt(t, bits, signed);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_INT, new Object[] {t, bits, signed});
        }
    }

    private static String implFitInt(String t, int bits, boolean signed) {
        if (bits != 8 && bits != 16 && bits != 32 && bits != 64) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        MigrateCore.Dec d = MigrateCore.readNumber(t, 1);
        BigInteger lo;
        BigInteger hi;
        if (signed) {
            lo = BigInteger.ONE.shiftLeft(bits - 1).negate();
            hi = BigInteger.ONE.shiftLeft(bits - 1).subtract(BigInteger.ONE);
        } else {
            lo = BigInteger.ZERO;
            hi = BigInteger.ONE.shiftLeft(bits).subtract(BigInteger.ONE);
        }
        if (d.v.compareTo(lo) < 0 || d.v.compareTo(hi) > 0) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.INT_OVERFLOW);
        }
        return d.v.toString();
    }

    /** 文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）。 */
    public static int length(String t, int unit) {
        try {
            return implLength(t, unit);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_LENGTH, new Object[] {t, unit});
        }
    }

    private static int implLength(String t, int unit) {
        if (unit < 0 || unit > 2) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        MigrateCore.surrogateFree(t);
        return MigrateCore.textLength(t, unit);
    }

    /** 文字列を上限の長さに切る（mode 0）／誤りにする（mode 1）。 */
    public static String fitText(String t, int mx, int unit, int mode) {
        try {
            return implFitText(t, mx, unit, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_FIT_TEXT, new Object[] {t, mx, unit, mode});
        }
    }

    private static String implFitText(String t, int mx, int unit, int mode) {
        if (mx < 1) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        if (mx > MAX_LEN) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE);
        }
        if (unit < 0 || unit > 2 || mode < 0 || mode > 1) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        MigrateCore.surrogateFree(t);
        List<Integer> cps = new ArrayList<Integer>();
        List<Integer> lens = new ArrayList<Integer>();       // CP932 で表せない文字があれば、長さの判定より先に INVALID
        for (int i = 0; i < t.length();) {
            int cp = t.codePointAt(i);
            i += Character.charCount(cp);
            cps.add(Integer.valueOf(cp));
            lens.add(Integer.valueOf(MigrateCore.charLen(cp, unit)));
        }
        int total = 0;
        int k = 0;
        while (k < cps.size() && total + lens.get(k).intValue() <= mx) {
            total += lens.get(k).intValue();
            k++;
        }
        if (k < cps.size() && mode == 1) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TEXT_TOO_LONG);
        }
        return t.substring(0, t.offsetByCodePoints(0, k));
    }

    /** 決まった幅まで詰める（side 0 は左に詰める・1 は右に詰める）。 */
    public static String pad(String t, int w, String fill, int side) {
        try {
            return implPad(t, w, fill, side);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_PAD, new Object[] {t, w, fill, side});
        }
    }

    private static String implPad(String t, int w, String fill, int side) {
        if (w < 0) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        if (w > MAX_LEN) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE);
        }
        if (MigrateCore.cpLen(fill) != 1 || (side != 0 && side != 1)) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        int n = MigrateCore.cpLen(t);
        if (n >= w) {
            return t;
        }
        StringBuilder sb = new StringBuilder();
        if (side == 0) {
            for (int i = n; i < w; i++) {
                sb.append(fill);
            }
            sb.append(t);
        } else {
            sb.append(t);
            for (int i = n; i < w; i++) {
                sb.append(fill);
            }
        }
        return sb.toString();
    }

    /** 文字列を切り出す（1 始まり・文字単位）。 */
    public static String substr(String t, int start, int ln) {
        try {
            return implSubstr(t, start, ln);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SUBSTR, new Object[] {t, start, ln});
        }
    }

    private static String implSubstr(String t, int start, int ln) {
        if (start < 1 || ln < 0) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        if (start > MAX_LEN || ln > MAX_LEN) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE);
        }
        int n = MigrateCore.cpLen(t);
        if (start - 1 >= n) {
            return "";
        }
        int end = Math.min(n, start - 1 + ln);
        int a = t.offsetByCodePoints(0, start - 1);
        int b = t.offsetByCodePoints(a, end - (start - 1));
        return t.substring(a, b);
    }

    /** 区切り文字で分けて n 番目（1 始まり）を取る。無ければ空。 */
    public static String splitPart(String t, String delim, int idx) {
        try {
            return implSplitPart(t, delim, idx);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_VALUE_SPLIT_PART, new Object[] {t, delim, idx});
        }
    }

    private static String implSplitPart(String t, String delim, int idx) {
        if (delim.isEmpty() || idx < 1) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        if (idx > MAX_LEN) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.VALUE_TOO_LARGE);
        }
        List<String> parts = MigrateCore.splitStr(t, delim);
        return idx <= parts.size() ? parts.get(idx - 1) : "";
    }
}
