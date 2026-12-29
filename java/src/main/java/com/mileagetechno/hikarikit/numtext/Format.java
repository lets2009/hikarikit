package com.mileagetechno.hikarikit.numtext;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** 固定小数・負の金額・万億の形・単位の書き出しと換算。 */
public final class Format {
    private Format() {
    }

    private static final BigInteger VALUE_LIMIT = BigInteger.TEN.pow(16);
    private static final long[] UNIT_FACTOR = {1L, 1000L, 10000L, 1000000L, 10000000L, 100000000L};

    private static String absDigits(long v) {
        return BigInteger.valueOf(v).abs().toString();
    }

    /**
     * 固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は INVALID）。withComma なら整数部を 3 桁区切り。
     * -123450・scale 2・区切りあり → {@code -1,234.50}。
     *
     * @param value 固定小数の整数
     * @param scale 小数点以下の桁数
     * @param withComma 整数部を 3 桁区切りにするか
     * @return 小数の文字列
     */
    public static String fixed(long value, int scale, boolean withComma) {
        try {
            return implFixed(value, scale, withComma);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_FIXED, new Object[] {value, scale, withComma});
        }
    }

    private static String implFixed(long value, int scale, boolean withComma) {
        Num.checkLongArg(value);
        if (scale < 0 || scale > 18) {
            throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.SCALE_OUT_OF_RANGE);
        }
        boolean neg = value < 0;
        StringBuilder s = new StringBuilder(absDigits(value));
        while (s.length() < scale + 1) {
            s.insert(0, '0');
        }
        String str = s.toString();
        String ip = scale > 0 ? str.substring(0, str.length() - scale) : str;
        String fp = scale > 0 ? str.substring(str.length() - scale) : "";
        if (withComma) {
            ip = Check.commas(ip);
        }
        return (neg ? "-" : "") + ip + (scale > 0 ? "." + fp : "");
    }

    /**
     * 負の金額の書き方（3 桁区切りつき）。style: 0 {@code -1,234}・1 {@code ▲1,234}・2 {@code △1,234}・3 {@code (1,234)}。0 以上は符号なし。
     *
     * @param amount 金額
     * @param style 書き方の番号
     * @return 文字列
     */
    public static String negative(long amount, int style) {
        try {
            return implNegative(amount, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_NEGATIVE, new Object[] {amount, style});
        }
    }

    private static String implNegative(long amount, int style) {
        Check.enumRange(style, 4);
        Num.checkLongArg(amount);
        String s = Check.commas(absDigits(amount));
        if (amount >= 0) {
            return s;
        }
        switch (style) {
            case 0:
                return "-" + s;
            case 1:
                return "▲" + s;
            case 2:
                return "△" + s;
            default:
                return "(" + s + ")";
        }
    }

    /**
     * {@code 3億5,000万} の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は RANGE）。
     *
     * @param amount 金額
     * @param style 0 そのまま・1 円つき
     * @return 文字列
     */
    public static String manOku(long amount, int style) {
        try {
            return implManOku(amount, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_MAN_OKU, new Object[] {amount, style});
        }
    }

    private static String implManOku(long amount, int style) {
        Check.enumRange(style, 2);
        Num.checkLongArg(amount);
        long a = Math.abs(amount);
        if (BigInteger.valueOf(a).compareTo(VALUE_LIMIT) >= 0) {
            throw HikariKitError.range("範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        long[] vals = {a / 1000000000000L, a / 100000000L % 10000L, a / 10000L % 10000L, a % 10000L};
        String[] units = {"兆", "億", "万", ""};
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < 4; i++) {
            if (vals[i] != 0) {
                sb.append(Check.commas(Long.toString(vals[i]))).append(units[i]);
            }
        }
        String s = sb.length() == 0 ? "0" : sb.toString();
        if (style == 1) {
            s += "円";
        }
        return (amount < 0 ? "-" : "") + s;
    }

    /**
     * 金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。
     * |amount| が 10^15 以上・結果が 10^18 以上は RANGE。途中の最大は 10^15 × 10^9。
     *
     * @param amount 金額（円）
     * @param unit 単位の番号
     * @param scale 小数点以下の桁数（0〜9）
     * @param rounding 端数処理
     * @return 固定小数の整数
     */
    public static long toUnit(long amount, int unit, int scale, int rounding) {
        try {
            return implToUnit(amount, unit, scale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_TO_UNIT, new Object[] {amount, unit, scale, rounding});
        }
    }

    private static long implToUnit(long amount, int unit, int scale, int rounding) {
        Check.enumRange(unit, 6);
        Check.mode(rounding);
        Num.checkLongArg(amount);
        if (scale < 0 || scale > 9) {
            throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS);
        }
        BigInteger a = BigInteger.valueOf(amount);
        if (a.abs().compareTo(Check.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("金額が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        BigInteger v = Num.roundDiv(a.multiply(Num.pow10(scale)), BigInteger.valueOf(UNIT_FACTOR[unit]), rounding);
        if (v.abs().compareTo(Check.FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        return v.longValue();
    }

    /**
     * 単位つきの固定小数（value・小数点以下 scale 桁）を円にする。toUnit の逆。|value| が 10^18 以上・結果が 10^15 以上は RANGE。
     *
     * @param value 固定小数の整数
     * @param scale 小数点以下の桁数（0〜9）
     * @param unit 単位の番号
     * @param rounding 端数処理
     * @return 金額（円）
     */
    public static long fromUnit(long value, int scale, int unit, int rounding) {
        try {
            return implFromUnit(value, scale, unit, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FORMAT_FROM_UNIT, new Object[] {value, scale, unit, rounding});
        }
    }

    private static long implFromUnit(long value, int scale, int unit, int rounding) {
        Check.enumRange(unit, 6);
        Check.mode(rounding);
        Num.checkLongArg(value);
        if (scale < 0 || scale > 9) {
            throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BAD_DIGITS);
        }
        BigInteger a = BigInteger.valueOf(value);
        if (a.abs().compareTo(Check.FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("値が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        BigInteger v = Num.roundDiv(a.multiply(BigInteger.valueOf(UNIT_FACTOR[unit])), Num.pow10(scale), rounding);
        if (v.abs().compareTo(Check.AMOUNT_LIMIT) >= 0) {
            throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        return v.longValue();
    }
}
