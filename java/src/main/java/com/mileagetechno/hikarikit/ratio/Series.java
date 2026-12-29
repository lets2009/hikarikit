package com.mileagetechno.hikarikit.ratio;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.N_MAX;
import static com.mileagetechno.hikarikit.bizcore.Scaled.divRound;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pDigits;
import static com.mileagetechno.hikarikit.bizcore.Scaled.pMode;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDlist;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.decRatio;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.needFlag;
import static com.mileagetechno.hikarikit.ratio.RatioUtil.sum;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.List;

/** 時系列（ratio.series.*）。移動平均・累計・累計構成比・指数。 */
public final class Series {
    private Series() {
    }

    /** 移動平均。window 件の窓。partial 0 は窓がそろうまで空、1 は足りない分だけで平均する。 */
    public static List<String> movingAverage(List<String> values, int window, int partial, int digits, int mode) {
        try {
            return implMovingAverage(values, window, partial, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_MOVING_AVERAGE, new Object[] {values, window, partial, digits, mode});
        }
    }

    private static List<String> implMovingAverage(List<String> values, int window, int partial, int digits, int mode) {
        DList l = parseDlist(values);
        if (window < 1 || window > N_MAX) {
            throw HikariKitError.invalidMsg("窓は 1〜100000 です", RatioErrorCodes.BAD_WINDOW);
        }
        int pt = needFlag(partial);
        int d = pDigits(digits);
        int m = pMode(mode);
        int n = l.xs.size();
        BigInteger[] pre = new BigInteger[n + 1];
        pre[0] = BigInteger.ZERO;
        for (int i = 0; i < n; i++) {
            pre[i + 1] = pre[i].add(l.xs.get(i));
        }
        List<String> out = new ArrayList<String>();
        for (int i = 0; i < n; i++) {
            int lo = Math.max(0, i - window + 1);
            int cnt = i - lo + 1;
            if (cnt < window && pt == 0) {
                out.add("");
            } else {
                out.add(fmtDec(divRound(pre[i + 1].subtract(pre[lo]), BigInteger.valueOf(cnt), d - l.s, m), d));
            }
        }
        return out;
    }

    /** 累計。答えが 64 ビットを超えたら RANGE。 */
    public static List<String> cumulative(List<String> values) {
        try {
            return implCumulative(values);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_CUMULATIVE, new Object[] {values});
        }
    }

    private static List<String> implCumulative(List<String> values) {
        DList l = parseDlist(values);
        List<String> out = new ArrayList<String>();
        BigInteger t = BigInteger.ZERO;
        for (BigInteger x : l.xs) {
            t = t.add(x);
            out.add(fmtAns(t, l.s));
        }
        return out;
    }

    /** 累計構成比（累計 ÷ 合計 × 100）。合計が 0 なら null。 */
    public static List<String> cumulativeShare(List<String> values, int digits, int mode) {
        try {
            return implCumulativeShare(values, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_CUMULATIVE_SHARE, new Object[] {values, digits, mode});
        }
    }

    private static List<String> implCumulativeShare(List<String> values, int digits, int mode) {
        DList l = parseDlist(values);
        int d = pDigits(digits);
        int m = pMode(mode);
        List<String> out = new ArrayList<String>();
        if (l.xs.isEmpty()) {
            return out;
        }
        BigInteger total = sum(l.xs);
        if (total.signum() == 0) {
            return null;
        }
        BigInteger t = BigInteger.ZERO;
        for (BigInteger x : l.xs) {
            t = t.add(x);
            out.add(fmtDec(decRatio(t, l.s, total, l.s, 100, d, m), d));
        }
        return out;
    }

    /** 指数（基準の位置（1 始まり）の値を 100 とした各値）。基準が 0 なら null。 */
    public static List<String> index(List<String> values, int basePos, int digits, int mode) {
        try {
            return implIndex(values, basePos, digits, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, RatioErrorCodes.LOOK_SERIES_INDEX, new Object[] {values, basePos, digits, mode});
        }
    }

    private static List<String> implIndex(List<String> values, int basePos, int digits, int mode) {
        DList l = parseDlist(values);
        if (basePos < 1) {
            throw HikariKitError.invalidMsg("基準の位置は 1 以上です", RatioErrorCodes.BAD_BASE_POSITION);
        }
        int d = pDigits(digits);
        int m = pMode(mode);
        if (basePos > l.xs.size()) {
            throw HikariKitError.invalidMsg("基準の位置が件数を超えています", RatioErrorCodes.BAD_BASE_POSITION);
        }
        BigInteger base = l.xs.get(basePos - 1);
        if (base.signum() == 0) {
            return null;
        }
        List<String> out = new ArrayList<String>();
        for (BigInteger x : l.xs) {
            out.add(fmtDec(decRatio(x, l.s, base, l.s, 100, d, m), d));
        }
        return out;
    }
}
