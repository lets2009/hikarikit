package com.mileagetechno.hikarikit.stats;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.strs;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 基本の統計（stats）の正解表（stats_*.tsv）を全関数・全件で照合し、個別の確かめも行う。 */
class StatsVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new HashMap<String, Def>();
        f.put("stats.basic.count", def("list:string", "int", a -> Stats.count(strs(a, 0))));
        f.put("stats.basic.sum", def("list:string", "string", a -> Stats.sum(strs(a, 0))));
        f.put("stats.basic.min", def("list:string", "string", a -> Stats.min(strs(a, 0))));
        f.put("stats.basic.max", def("list:string", "string", a -> Stats.max(strs(a, 0))));
        f.put("stats.basic.range", def("list:string", "string", a -> Stats.range(strs(a, 0))));
        f.put("stats.basic.mean", def("list:string int enum", "string", a -> Stats.mean(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("stats.basic.median", def("list:string int enum", "string", a -> Stats.median(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("stats.basic.mode", def("list:string enum", "string", a -> Stats.mode(strs(a, 0), i(a, 1))));
        f.put("stats.basic.modes", def("list:string", "list:string", a -> Stats.modes(strs(a, 0))));
        f.put("stats.basic.quantile", def("list:string string enum int enum", "string",
                a -> Stats.quantile(strs(a, 0), s(a, 1), i(a, 2), i(a, 3), i(a, 4))));
        f.put("stats.basic.iqr", def("list:string enum int enum", "string",
                a -> Stats.iqr(strs(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        f.put("stats.basic.variance", def("list:string enum int enum", "string",
                a -> Stats.variance(strs(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        f.put("stats.basic.stddev", def("list:string enum int enum", "string",
                a -> Stats.stddev(strs(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        f.put("stats.basic.covariance", def("list:string list:string enum int enum", "string",
                a -> Stats.covariance(strs(a, 0), strs(a, 1), i(a, 2), i(a, 3), i(a, 4))));
        f.put("stats.basic.weighted_mean", def("list:string list:string int enum", "string",
                a -> Stats.weightedMean(strs(a, 0), strs(a, 1), i(a, 2), i(a, 3))));
        f.put("stats.basic.sqrt", def("string int enum", "string", a -> Stats.sqrt(s(a, 0), i(a, 1), i(a, 2))));
        f.put("stats.basic.round", def("string int enum", "string", a -> Stats.round(s(a, 0), i(a, 1), i(a, 2))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(17, f.size());
        assertTrue(check(f, "stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv") > 100);
    }

    @Test
    void 平均と標準偏差() {
        List<String> v = Arrays.asList("2", "4", "4", "4", "5", "5", "7", "9");
        assertEquals("5.00", Stats.mean(v, 2, 1));
        assertEquals("2.00", Stats.stddev(v, 0, 2, 1));
    }

    @Test
    void 途中が64ビットを超えても答えが入れば返す() {
        String m = "999999999999999";
        List<String> v = new ArrayList<String>(Collections.nCopies(9300, m));
        v.addAll(Collections.nCopies(9300, "-" + m));
        v.add("7");
        assertEquals("7", Stats.sum(v));
        assertEquals("250000000000.00", Stats.variance(Arrays.asList("0", "999999.999999999"), 0, 2, 1));
        HikariKitError e = assertThrows(HikariKitError.class, () -> Stats.sum(Collections.nCopies(9300, m)));
        assertEquals(ErrorKind.RANGE, e.getKind());
    }

    @Test
    void 値なしはNull() {
        assertNull(Stats.min(new ArrayList<String>()));
        assertNull(Stats.mean(new ArrayList<String>(), 2, 1));
        assertNull(Stats.mode(Arrays.asList("1", "2", "3"), 0));
    }
}
