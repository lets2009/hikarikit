package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.tsugo.Combination;
import com.mileagetechno.hikarikit.tsugo.Match;
import com.mileagetechno.hikarikit.tsugo.MatchRow;
import java.util.ArrayList;
import java.util.List;

/** 突合モジュールの関数。 */
public final class TsugoFns {
    private TsugoFns() {
    }

    private static List<List<String>> reconcile(Object[] a) {
        List<List<String>> out = new ArrayList<List<String>>();
        for (MatchRow r : Match.reconcile(table(a, 0), table(a, 1), s(a, 2))) {
            out.add(r.toList());
        }
        return out;
    }

    private static String summary(Object[] a) {
        List<MatchRow> rows = new ArrayList<MatchRow>();
        for (List<String> r : table(a, 0)) {
            rows.add(new MatchRow(r.get(0), 0, 0, ""));
        }
        return Match.summary(rows);
    }

    @SuppressWarnings("unchecked")
    private static String find(Object[] a) {
        List<Long> amounts = new ArrayList<Long>();
        for (Object x : (List<Object>) a[0]) {
            amounts.add((Long) x);
        }
        StringBuilder sb = new StringBuilder();
        for (Integer i : Combination.find(amounts, l(a, 1), s(a, 2))) {
            if (sb.length() > 0) {
                sb.append('|');
            }
            sb.append(i);
        }
        return sb.toString();
    }

    public static void register(Reg r) {
        r.add("tsugo.match.reconcile", "table table string", "table", TsugoFns::reconcile);
        r.add("tsugo.match.summary", "table", "string", TsugoFns::summary);
        r.add("tsugo.combination.find", "list:long long string", "string", TsugoFns::find);
    }
}
