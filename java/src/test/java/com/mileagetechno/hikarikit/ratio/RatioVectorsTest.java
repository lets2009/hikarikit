package com.mileagetechno.hikarikit.ratio;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.i;
import static com.mileagetechno.hikarikit.WireVectors.s;
import static com.mileagetechno.hikarikit.WireVectors.table;
import static com.mileagetechno.hikarikit.WireVectors.strs;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.WireVectors.Def;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Test;

/** ratio モジュールのテスト（全言語共通の正解表 ratio_rate.tsv ratio_series.tsv を、全関数・全件で照合）。表は実行役（RatioFns）と同じ形。 */
class RatioVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("ratio.rate.percent", def("string string enum int enum", "string",
                a -> Rate.percent(s(a, 0), s(a, 1), i(a, 2), i(a, 3), i(a, 4))));
        f.put("ratio.rate.share", def("list:string int enum", "list:string", a -> Rate.share(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("ratio.rate.share_fit", def("list:string int", "list:string", a -> Rate.shareFit(strs(a, 0), i(a, 1))));
        f.put("ratio.rate.growth", def("string string int enum", "string", a -> Rate.growth(s(a, 0), s(a, 1), i(a, 2), i(a, 3))));
        f.put("ratio.rate.achievement", def("string string string int enum", "string",
                a -> Rate.achievement(s(a, 0), s(a, 1), s(a, 2), i(a, 3), i(a, 4))));
        f.put("ratio.rate.contribution", def("list:string list:string enum int enum", "list:string",
                a -> Rate.contribution(strs(a, 0), strs(a, 1), i(a, 2), i(a, 3), i(a, 4))));
        f.put("ratio.rate.series_change", def("table int int enum", "table",
                a -> Rate.seriesChange(table(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        f.put("ratio.series.moving_average", def("list:string int int int enum", "list:string",
                a -> Series.movingAverage(strs(a, 0), i(a, 1), i(a, 2), i(a, 3), i(a, 4))));
        f.put("ratio.series.cumulative", def("list:string", "list:string", a -> Series.cumulative(strs(a, 0))));
        f.put("ratio.series.cumulative_share", def("list:string int enum", "list:string",
                a -> Series.cumulativeShare(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("ratio.series.index", def("list:string int int enum", "list:string",
                a -> Series.index(strs(a, 0), i(a, 1), i(a, 2), i(a, 3))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(11, f.size());
        int n = check(f, "ratio_rate.tsv", "ratio_series.tsv");
        assertTrue(n >= 611, "照合した件数: " + n);
    }
}
