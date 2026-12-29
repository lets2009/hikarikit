package com.mileagetechno.hikarikit.aggregate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.pdate;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needList;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** 年齢階級（aggregate.age.*）。 */
public final class Age {
    private Age() {
    }

    private static final int AGE_MAX = 200;

    /** 満年齢（誕生日の前日までは 1 を引く）。 */
    private static int age(int birth, int on) {
        int[] b = DateCore.fromOrd(birth);
        int[] o = DateCore.fromOrd(on);
        int a = o[0] - b[0];
        if (o[1] * 100 + o[2] < b[1] * 100 + b[2]) {
            a--;
        }
        return a;
    }

    private static void needBand(int width, int openFrom) {
        if (width < 1 || width > 100) {
            throw HikariKitError.invalidMsg("幅は 1〜100 です", AggregateErrorCodes.BAD_BAND_WIDTH);
        }
        if (openFrom < 0 || openFrom > AGE_MAX) {
            throw HikariKitError.invalidMsg("まとめる年齢は 0〜200 です", AggregateErrorCodes.BAD_OPEN_FROM);
        }
        if (openFrom > 0 && openFrom % width != 0) {
            throw HikariKitError.invalidMsg("まとめる年齢は幅の倍数です", AggregateErrorCodes.BAD_OPEN_FROM);
        }
    }

    /** 年齢の階級名（幅 width ごと「35-39」、openFrom 以上は「65+」。openFrom 0 はまとめない）。 */
    public static String ageBand(int age, int width, int openFrom) {
        try {
            return implAgeBand(age, width, openFrom);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_AGE_AGE_BAND, new Object[] {age, width, openFrom});
        }
    }

    private static String implAgeBand(int age, int width, int openFrom) {
        if (age < 0) {
            throw HikariKitError.invalidMsg("年齢が負です", AggregateErrorCodes.AGE_NEGATIVE);
        }
        if (age > AGE_MAX) {
            throw HikariKitError.range("年齢は 200 までです", AggregateErrorCodes.AGE_TOO_LARGE);
        }
        needBand(width, openFrom);
        if (openFrom > 0 && age >= openFrom) {
            return openFrom + "+";
        }
        int lo = age / width * width;
        return lo + "-" + (lo + width - 1);
    }

    /** 生年月日の一覧を基準日 asof の年齢で階級に分けて [階級, 人数] を返す（空の階級も補う）。 */
    public static List<List<String>> byAgeBand(List<String> births, String asof, int width, int openFrom) {
        try {
            return implByAgeBand(births, asof, width, openFrom);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_AGE_BY_AGE_BAND, new Object[] {births, asof, width, openFrom});
        }
    }

    private static List<List<String>> implByAgeBand(List<String> births, String asof, int width, int openFrom) {
        List<String> bs = needList(births);
        int on = pdate(asof);
        needBand(width, openFrom);
        List<Integer> ds = new ArrayList<Integer>();
        for (String b : bs) {
            ds.add(pdate(b));
        }
        for (int d : ds) {
            if (d > on) {
                throw HikariKitError.invalidMsg("基準日より後の生年月日があります", AggregateErrorCodes.BIRTH_AFTER_BASE_DATE);
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (ds.isEmpty()) {
            return out;
        }
        List<Integer> ages = new ArrayList<Integer>();
        int mx = 0;
        for (int d : ds) {
            int a = age(d, on);
            ages.add(a);
            mx = ages.size() == 1 ? a : Math.max(mx, a);
        }
        if (mx > AGE_MAX) {
            throw HikariKitError.range("年齢は 200 までです", AggregateErrorCodes.AGE_TOO_LARGE);
        }
        Map<Integer, Integer> cnt = new HashMap<Integer, Integer>();
        int lo = 0;
        int hi = 0;
        boolean first = true;
        for (int a : ages) {
            int k = (openFrom > 0 && a >= openFrom) ? openFrom : a / width * width;
            Integer c = cnt.get(k);
            cnt.put(k, c == null ? 1 : c + 1);
            lo = first ? k : Math.min(lo, k);
            hi = first ? k : Math.max(hi, k);
            first = false;
        }
        for (int k = lo; k <= hi; k += width) {
            String lab = (openFrom > 0 && k >= openFrom) ? openFrom + "+" : k + "-" + (k + width - 1);
            Integer c = cnt.get(k);
            out.add(new ArrayList<String>(Arrays.asList(lab, Integer.toString(c == null ? 0 : c))));
        }
        return out;
    }
}
