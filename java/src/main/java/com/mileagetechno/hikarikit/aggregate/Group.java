package com.mileagetechno.hikarikit.aggregate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.colDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.DIG_FRAC;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;
import static com.mileagetechno.hikarikit.bizcore.Scaled.scaledDiv;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** キーごとの集計（aggregate.group.*）。 */
public final class Group {
    private Group() {
    }

    private static final List<String> KNOWN = Arrays.asList("order", "digits", "mode");

    /**
     * 表 [キー, 金額] をキーごとに集計して [キー, 件数, 合計, 最小, 最大, 平均] を返す。
     * spec: order（first は初めて出た順・asc は昇順。既定 first）・digits（既定 2）・mode（既定 1）。
     */
    public static List<List<String>> groupBy(List<List<String>> table, String spec) {
        try {
            return implGroupBy(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_GROUP_GROUP_BY, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implGroupBy(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, KNOWN, Arrays.<String>asList());
        String order = sp.containsKey("order") ? sp.get("order") : "first";
        int d = (int) Spec.specInt(sp, "digits", 0L, (long) DIG_FRAC, 2L);
        int m = (int) Spec.specInt(sp, "mode", 0L, 3L, 1L);
        if (!order.equals("first") && !order.equals("asc")) {
            throw HikariKitError.invalid("order", "order は first か asc です", AggregateErrorCodes.BAD_ORDER);
        }
        DList l = colDec(rows, 1);
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        Map<String, List<BigInteger>> g = new LinkedHashMap<String, List<BigInteger>>();
        for (int i = 0; i < rows.size(); i++) {
            String key = rows.get(i).get(0);
            List<BigInteger> v = g.get(key);
            if (v == null) {
                v = new ArrayList<BigInteger>();
                g.put(key, v);
            }
            v.add(l.xs.get(i));
        }
        for (String key : Cross.orderKeys(g.keySet(), order)) {
            List<BigInteger> v = g.get(key);
            BigInteger t = BigInteger.ZERO;
            for (BigInteger x : v) {
                t = t.add(x);
            }
            out.add(new ArrayList<String>(Arrays.asList(key, Integer.toString(v.size()), fmtAns(t, l.s),
                    fmtDec(Collections.min(v), l.s), fmtDec(Collections.max(v), l.s),
                    fmtDec(scaledDiv(t, BigInteger.valueOf(v.size()), l.s, d, m), d))));
        }
        return out;
    }
}
