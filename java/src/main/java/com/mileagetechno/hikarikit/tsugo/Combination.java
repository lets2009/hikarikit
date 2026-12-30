package com.mileagetechno.hikarikit.tsugo;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

/** 合算が合う組み合わせの探索（まとめ払いの消込など）。仕様は 説明書_突合モジュール.md。 */
public final class Combination {
    private Combination() {
    }

    private static final long AMOUNT_MAX = 1000000000000000L;
    private static final Pattern MAX = Pattern.compile("[1-9][0-9]{0,2}");
    private static final Pattern TOL = Pattern.compile("0|[1-9][0-9]{0,14}");
    private static final Pattern LIMIT = Pattern.compile("[1-9][0-9]{0,11}");

    /** 既定の spec（{@code max=5;tol=0;limit=1000000}）で探す。 */
    public static List<Integer> find(List<Long> amounts, long target) {
        return find(amounts, target, "");
    }

    /**
     * amounts（金額の並び）から、合計が target（± tol）になる組み合わせを 1 つ探し、件番号（1 始まり・昇順）を返す。
     * 見つからなければ空。
     *
     * @throws HikariKitTsugoException spec が不正、金額が 0〜10^15 の外のとき
     */
    public static List<Integer> find(List<Long> amounts, long target, String spec) {
        try {
            return implFind(amounts, target, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TsugoErrorCodes.LOOK_COMBINATION_FIND, new Object[] {amounts, target, spec});
        }
    }

    private static List<Integer> implFind(List<Long> amounts, long target, String spec) {
        int mx = 5;
        long tol = 0;
        long limit = 1000000L;
        if (!spec.isEmpty()) {
            boolean seenMax = false;
            boolean seenTol = false;
            boolean seenLimit = false;
            for (String part : spec.split(";", -1)) {
                int i = part.indexOf('=');
                if (i < 0) {
                    throw new HikariKitTsugoException(TsugoErrorCodes.SPEC_SYNTAX, "spec は 名前=値 を ; でつなぐ");
                }
                String name = part.substring(0, i);
                String v = part.substring(i + 1);
                if (name.equals("max") && !seenMax && MAX.matcher(v).matches()) {
                    seenMax = true;
                    mx = Integer.parseInt(v);
                } else if (name.equals("tol") && !seenTol && TOL.matcher(v).matches()) {
                    seenTol = true;
                    tol = Long.parseLong(v);
                } else if (name.equals("limit") && !seenLimit && LIMIT.matcher(v).matches()) {
                    seenLimit = true;
                    limit = Long.parseLong(v);
                } else {
                    throw new HikariKitTsugoException(TsugoErrorCodes.BAD_FIND_SPEC, "spec が不正です: " + part);
                }
            }
            if (mx > 100) {
                throw new HikariKitTsugoException(TsugoErrorCodes.MAX_TOO_LARGE, "max は 1〜100");
            }
        }
        if (target < 0 || target > AMOUNT_MAX) {
            throw new HikariKitTsugoException(TsugoErrorCodes.AMOUNT_OUT_OF_RANGE, "金額は 0〜10^15");
        }
        for (Long a : amounts) {
            if (a.longValue() < 0 || a.longValue() > AMOUNT_MAX) {
                throw new HikariKitTsugoException(TsugoErrorCodes.AMOUNT_OUT_OF_RANGE, "金額は 0〜10^15");
            }
        }
        int n = amounts.size();
        long examined = 0;
        for (int k = 1; k <= Math.min(mx, n); k++) {
            int[] idx = new int[k];
            for (int i = 0; i < k; i++) {
                idx[i] = i;
            }
            while (true) {
                examined++;
                long total = 0;
                for (int i : idx) {
                    total += amounts.get(i).longValue();
                }
                if (Math.abs(total - target) <= tol) {
                    List<Integer> out = new ArrayList<Integer>();
                    for (int i : idx) {
                        out.add(i + 1);
                    }
                    return out;
                }
                if (examined >= limit) {
                    return new ArrayList<Integer>();
                }
                int p = k - 1;
                while (p >= 0 && idx[p] == n - k + p) {
                    p--;
                }
                if (p < 0) {
                    break;
                }
                idx[p]++;
                for (int q = p + 1; q < k; q++) {
                    idx[q] = idx[q - 1] + 1;
                }
            }
        }
        return new ArrayList<Integer>();
    }
}
