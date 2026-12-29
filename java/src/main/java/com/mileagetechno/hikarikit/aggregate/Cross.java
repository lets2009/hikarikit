package com.mileagetechno.hikarikit.aggregate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.colDec;
import static com.mileagetechno.hikarikit.aggregate.AggUtil.sortedCp;
import static com.mileagetechno.hikarikit.bizcore.Scaled.ck;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needRows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.DList;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** クロス集計（aggregate.cross.*）。 */
public final class Cross {
    private Cross() {
    }

    private static final List<String> KNOWN = Arrays.asList("agg", "order", "total", "label");

    static List<String> orderKeys(Collection<String> keysInOrder, String order) {
        return order.equals("first") ? new ArrayList<String>(keysInOrder) : sortedCp(keysInOrder);
    }

    private static String f(BigInteger v, boolean isSum, int s) {
        return isSum ? fmtAns(v, s) : ck(v).toString();
    }

    /**
     * 表 [行キー, 列キー, 金額] のクロス集計。先頭行が見出し、total=1 なら合計の行と列を足す。
     * spec: agg（sum か count。既定 sum）・order（first か asc。既定 first）・total（既定 0）・label（合計の見出し。既定「合計」）。
     */
    public static List<List<String>> crosstab(List<List<String>> table, String spec) {
        try {
            return implCrosstab(table, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, AggregateErrorCodes.LOOK_CROSS_CROSSTAB, new Object[] {table, spec});
        }
    }

    private static List<List<String>> implCrosstab(List<List<String>> table, String spec) {
        List<List<String>> rows = needRows(table);
        Map<String, String> sp = Spec.parse(spec, KNOWN, Arrays.<String>asList());
        String agg = sp.containsKey("agg") ? sp.get("agg") : "sum";
        String order = sp.containsKey("order") ? sp.get("order") : "first";
        int total = (int) Spec.specInt(sp, "total", 0L, 1L, 0L);
        String label = sp.containsKey("label") ? sp.get("label") : "合計";
        if (!agg.equals("sum") && !agg.equals("count")) {
            throw HikariKitError.invalid("agg", "agg は sum か count です", AggregateErrorCodes.BAD_AGG);
        }
        if (!order.equals("first") && !order.equals("asc")) {
            throw HikariKitError.invalid("order", "order は first か asc です", AggregateErrorCodes.BAD_ORDER);
        }
        boolean isSum = agg.equals("sum");
        for (List<String> r : rows) {
            if (r.size() < (isSum ? 3 : 2)) {
                throw HikariKitError.invalidMsg("行の列が足りません", AggregateErrorCodes.ROW_TOO_SHORT);
            }
        }
        List<BigInteger> xs;
        int s;
        if (isSum) {
            DList l = colDec(rows, 2);
            xs = l.xs;
            s = l.s;
        } else {
            xs = new ArrayList<BigInteger>();
            for (int i = 0; i < rows.size(); i++) {
                xs.add(BigInteger.ZERO);
            }
            s = 0;
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (rows.isEmpty()) {
            return out;
        }
        Set<String> rk = new LinkedHashSet<String>();
        Set<String> ckeys0 = new LinkedHashSet<String>();
        for (List<String> r : rows) {
            rk.add(r.get(0));
            ckeys0.add(r.get(1));
        }
        List<String> rkeys = orderKeys(rk, order);
        List<String> ckeys = orderKeys(ckeys0, order);
        Map<String, Map<String, BigInteger>> cell = new HashMap<String, Map<String, BigInteger>>();
        for (int i = 0; i < rows.size(); i++) {
            List<String> r = rows.get(i);
            Map<String, BigInteger> m = cell.get(r.get(0));
            if (m == null) {
                m = new HashMap<String, BigInteger>();
                cell.put(r.get(0), m);
            }
            BigInteger old = m.get(r.get(1));
            m.put(r.get(1), (old == null ? BigInteger.ZERO : old).add(isSum ? xs.get(i) : BigInteger.ONE));
        }
        List<String> head = new ArrayList<String>();
        head.add("");
        head.addAll(ckeys);
        if (total != 0) {
            head.add(label);
        }
        out.add(head);
        BigInteger[] coltot = new BigInteger[ckeys.size()];
        Arrays.fill(coltot, BigInteger.ZERO);
        BigInteger grand = BigInteger.ZERO;
        for (String rkey : rkeys) {
            List<String> line = new ArrayList<String>();
            line.add(rkey);
            BigInteger rt = BigInteger.ZERO;
            Map<String, BigInteger> m = cell.get(rkey);
            for (int j = 0; j < ckeys.size(); j++) {
                BigInteger v = m.get(ckeys.get(j)); // 行のキーは必ず cell にある
                if (v == null) {
                    v = BigInteger.ZERO;
                }
                line.add(f(v, isSum, s));
                rt = rt.add(v);
                coltot[j] = coltot[j].add(v);
            }
            grand = grand.add(rt);
            if (total != 0) {
                line.add(f(rt, isSum, s));
            }
            out.add(line);
        }
        if (total != 0) {
            List<String> line = new ArrayList<String>();
            line.add(label);
            for (BigInteger v : coltot) {
                line.add(f(v, isSum, s));
            }
            line.add(f(grand, isSum, s));
            out.add(line);
        }
        return out;
    }
}
