package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.doitsu.Cluster;
import com.mileagetechno.hikarikit.doitsu.GroupRow;
import com.mileagetechno.hikarikit.doitsu.PairRow;
import com.mileagetechno.hikarikit.doitsu.Score;
import java.util.ArrayList;
import java.util.List;

/** 同一判定モジュールの関数。 */
public final class DoitsuFns {
    private DoitsuFns() {
    }

    @SuppressWarnings("unchecked")
    private static List<String> row(Object[] a, int k) {
        List<String> out = new ArrayList<String>();
        for (Object x : (List<Object>) a[k]) {
            out.add((String) x);
        }
        return out;
    }

    private static String pair(Object[] a) {
        return Score.pair(row(a, 0), row(a, 1), s(a, 2)).toString();
    }

    private static List<List<String>> group(Object[] a) {
        List<List<String>> out = new ArrayList<List<String>>();
        for (GroupRow r : Cluster.group(table(a, 0), s(a, 1))) {
            out.add(r.toList());
        }
        return out;
    }

    private static List<List<String>> pairs(Object[] a) {
        List<List<String>> out = new ArrayList<List<String>>();
        for (PairRow r : Cluster.pairs(table(a, 0), s(a, 1))) {
            out.add(r.toList());
        }
        return out;
    }

    public static void register(Reg r) {
        r.add("doitsu.score.pair", "list:string list:string string", "string", DoitsuFns::pair);
        r.add("doitsu.cluster.group", "table string", "table", DoitsuFns::group);
        r.add("doitsu.cluster.pairs", "table string", "table", DoitsuFns::pairs);
    }
}
