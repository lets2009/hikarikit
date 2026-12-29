package com.mileagetechno.hikarikit.numtext;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** 固定小数の桁数を変える。 */
public final class Fixed {
    private Fixed() {
    }

    /**
     * 固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は RANGE。途中の最大は 10^18 × 10^18。
     *
     * @param value 固定小数の整数
     * @param fromScale 今の小数点以下の桁数（0〜18）
     * @param toScale 変えたあとの桁数（0〜18）
     * @param rounding 端数処理
     * @return 変えたあとの固定小数の整数
     */
    public static long rescale(long value, int fromScale, int toScale, int rounding) {
        try {
            return implRescale(value, fromScale, toScale, rounding);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumtextErrorCodes.LOOK_FIXED_RESCALE, new Object[] {value, fromScale, toScale, rounding});
        }
    }

    private static long implRescale(long value, int fromScale, int toScale, int rounding) {
        Check.mode(rounding);
        Num.checkLongArg(value);
        if (fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18) {
            throw HikariKitError.invalidMsg("小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.SCALE_OUT_OF_RANGE);
        }
        BigInteger a = BigInteger.valueOf(value);
        if (a.abs().compareTo(Check.FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("値が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        BigInteger v;
        if (toScale >= fromScale) {
            v = a.multiply(Num.pow10(toScale - fromScale));
        } else {
            v = Num.roundDiv(a, Num.pow10(fromScale - toScale), rounding);
        }
        if (v.abs().compareTo(Check.FIXED_LIMIT) >= 0) {
            throw HikariKitError.range("結果が範囲の外です", NumtextErrorCodes.VALUE_OUT_OF_RANGE);
        }
        return v.longValue();
    }
}
