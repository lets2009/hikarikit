package com.mileagetechno.hikarikit.aggregate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.colDec;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.pdate;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Spec;
import com.mileagetechno.hikarikit.datescalc.DateCalc;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datescalc.DatesCalcErrorCodes;
import com.mileagetechno.hikarikit.datesterms.Terms;
import java.math.BigInteger;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;

/** 期間の名前（aggregate.period.*）。日・週・月・四半期・半期・年度・年・月度の名前、期間の一覧、期間ごとの集計。 */
public final class Period {
    private Period() {
    }

    /** 期間の一覧・欠けた期間の補いで数える日数の上限 */
    static final int SPAN_MAX = 36600;
    private static final List<String> KNOWN = Arrays.asList("start", "closing", "naming", "fill");

    private static String pad(long v, int w) {
        return DateCore.zpad(v, w);
    }

    /**
     * 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
     * closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）。
     * 戻り値は {start, closing, naming, fill}。
     */
    private static int[] periodArgs(String spec, int unit) {
        Map<String, String> sp = Spec.parse(spec, KNOWN, Arrays.<String>asList(), "spec");
        if ((unit == 3 || unit == 4 || unit == 5) && !sp.containsKey("start")) {
            throw HikariKitError.invalid("start", "start が必要です", BizcoreErrorCodes.SPEC_MISSING_NAME);
        }
        if (unit == 7 && !sp.containsKey("closing")) {
            throw HikariKitError.invalid("closing", "closing が必要です", BizcoreErrorCodes.SPEC_MISSING_NAME);
        }
        int start = (int) Spec.specInt(sp, "start", 1L, 12L, 4L);
        int closing = (int) Spec.specInt(sp, "closing", 0L, 31L, 31L);
        int naming = (int) Spec.specInt(sp, "naming", 0L, 1L, 0L);
        if (unit == 7 && naming == 1 && closing > 28) {
            throw HikariKitError.invalid("naming", "naming=1 の締め日は 0〜28 です", AggregateErrorCodes.BAD_NAMING_CLOSING);
        }
        int fill = (int) Spec.specInt(sp, "fill", 0L, 1L, 0L);
        return new int[] {start, closing, naming, fill};
    }

    private static int needUnit(int unit) {
        if (unit < 0 || unit > 7) {
            throw HikariKitError.invalidMsg("単位は 0〜7 です", ComErrorCodes.BAD_ENUM);
        }
        return unit;
    }

    /** 通日 n の期間の名前。 */
    static String label(int n, int unit, int start, int closing, int naming) {
        int[] ymd = DateCore.fromOrd(n);
        if (unit == 0) {
            return DateCore.fmtDate(n);
        }
        LocalDate d = DateCore.dateOf(n);
        if (unit == 1) {
            return pad(DateCalc.isoWeekYear(d), 4) + "-W" + pad(DateCalc.isoWeek(d), 2);
        }
        if (unit == 2) {
            return pad(ymd[0], 4) + "-" + pad(ymd[1], 2);
        }
        if (unit == 3) {
            return pad(DateCalc.fiscalYear(d, start), 4) + "-Q" + DateCalc.fiscalQuarter(d, start);
        }
        if (unit == 4) {
            return pad(DateCalc.fiscalYear(d, start), 4) + "-H" + DateCalc.fiscalHalf(d, start);
        }
        if (unit == 5) {
            return pad(DateCalc.fiscalYear(d, start), 4);
        }
        if (unit == 6) {
            return pad(ymd[0], 4);
        }
        return Terms.fiscalMonth(d, closing, naming);   // 月度は dates_terms と同じ答え
    }

    static List<String> allLabels(int n1, int n2, int unit, int start, int closing, int naming) {
        if (n2 - n1 > SPAN_MAX) {
            throw HikariKitError.range("期間が長すぎます", AggregateErrorCodes.PERIOD_TOO_LONG);
        }
        TreeSet<String> seen = new TreeSet<String>();
        for (int n = n1; n <= n2; n++) {
            seen.add(label(n, unit, start, closing, naming));
        }
        return new ArrayList<String>(seen);
    }

    /** 日付 date（YYYY-MM-DD）の期間の名前。単位 0 日・1 ISO 週・2 月・3 四半期・4 半期・5 年度・6 年・7 月度。 */
    public static String periodOf(String date, int unit, String spec) {
        try {
            return implPeriodOf(date, unit, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_PERIOD_OF, new Object[] {date, unit, spec});
        }
    }

    private static String implPeriodOf(String date, int unit, String spec) {
        int d = pdate(date);
        int u = needUnit(unit);
        int[] a = periodArgs(spec, u);
        return label(d, u, a[0], a[1], a[2]);
    }

    /** from〜to に含まれる期間の名前の一覧（昇順）。36,600 日まで。 */
    public static List<String> listPeriods(String fromDate, String toDate, int unit, String spec) {
        try {
            return implListPeriods(fromDate, toDate, unit, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_LIST_PERIODS, new Object[] {fromDate, toDate, unit, spec});
        }
    }

    private static List<String> implListPeriods(String fromDate, String toDate, int unit, String spec) {
        int a = pdate(fromDate);
        int b = pdate(toDate);
        int u = needUnit(unit);
        int[] p = periodArgs(spec, u);
        if (a > b) {
            throw HikariKitError.invalidMsg("開始が終了より後です", DatesCalcErrorCodes.PERIOD_REVERSED);
        }
        return allLabels(a, b, u, p[0], p[1], p[2]);
    }

    /** 表 [日付, 金額] を期間ごとに集計して [期間, 件数, 合計] を返す。fill=1 なら欠けた期間も 0 件で補う。 */
    public static List<List<String>> byPeriod(List<List<String>> table, int unit, String spec) {
        try {
            return implByPeriod(table, unit, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_PERIOD_BY_PERIOD, new Object[] {table, unit, spec});
        }
    }

    private static List<List<String>> implByPeriod(List<List<String>> table, int unit, String spec) {
        List<List<String>> rows = needRows(table);
        int u = needUnit(unit);
        int[] p = periodArgs(spec, u);
        List<Integer> dates = new ArrayList<Integer>();
        for (List<String> r : rows) {
            if (r.size() < 2) {
                throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT);
            }
            dates.add(pdate(r.get(0)));
        }
        DList l = colDec(rows, 1);
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        Map<String, long[]> cnt = new HashMap<String, long[]>();
        Map<String, BigInteger> tot = new HashMap<String, BigInteger>();
        for (int i = 0; i < dates.size(); i++) {
            String lab = label(dates.get(i), u, p[0], p[1], p[2]);
            long[] c = cnt.get(lab);
            if (c == null) {
                c = new long[1];
                cnt.put(lab, c);
                tot.put(lab, BigInteger.ZERO);
            }
            c[0]++;
            tot.put(lab, tot.get(lab).add(l.xs.get(i)));
        }
        List<String> labs;
        if (p[3] != 0) {
            int lo = dates.get(0);
            int hi = dates.get(0);
            for (int x : dates) {
                lo = Math.min(lo, x);
                hi = Math.max(hi, x);
            }
            labs = allLabels(lo, hi, u, p[0], p[1], p[2]);
        } else {
            labs = new ArrayList<String>(new TreeSet<String>(cnt.keySet()));
        }
        for (String lab : labs) {
            long[] c = cnt.get(lab);
            BigInteger t = tot.get(lab);
            out.add(new ArrayList<String>(Arrays.asList(lab, Long.toString(c == null ? 0 : c[0]),
                    fmtAns(t == null ? BigInteger.ZERO : t, l.s))));
        }
        return out;
    }
}
