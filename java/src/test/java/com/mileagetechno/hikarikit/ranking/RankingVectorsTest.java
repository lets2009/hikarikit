package com.mileagetechno.hikarikit.ranking;

import static com.mileagetechno.hikarikit.WireVectors.check;
import static com.mileagetechno.hikarikit.WireVectors.def;
import static com.mileagetechno.hikarikit.WireVectors.b;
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

/** ranking モジュールのテスト（全言語共通の正解表 ranking_abc.tsv ranking_rank.tsv を、全関数・全件で照合）。表は実行役（RankingFns）と同じ形。 */
class RankingVectorsTest {
    private static Map<String, Def> fns() {
        Map<String, Def> f = new TreeMap<String, Def>();
        f.put("ranking.rank.rank", def("list:string enum enum", "list:string", a -> Rank.rank(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("ranking.rank.rank_table", def("table enum enum", "table", a -> Rank.rankTable(table(a, 0), i(a, 1), i(a, 2))));
        f.put("ranking.rank.top_n", def("table int enum bool", "table", a -> Rank.topN(table(a, 0), i(a, 1), i(a, 2), b(a, 3))));
        f.put("ranking.rank.percent_rank", def("list:string string int enum", "string",
                a -> Rank.percentRank(strs(a, 0), s(a, 1), i(a, 2), i(a, 3))));
        f.put("ranking.rank.deviation_score", def("list:string int enum", "list:string",
                a -> Rank.deviationScore(strs(a, 0), i(a, 1), i(a, 2))));
        f.put("ranking.abc.classify", def("table string", "table", a -> Abc.classify(table(a, 0), s(a, 1))));
        f.put("ranking.abc.summary", def("table int enum", "table", a -> Abc.summary(table(a, 0), i(a, 1), i(a, 2))));
        f.put("ranking.abc.pareto_count", def("list:string string", "int", a -> Abc.paretoCount(strs(a, 0), s(a, 1))));
        return f;
    }

    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Def> f = fns();
        assertEquals(8, f.size());
        int n = check(f, "ranking_abc.tsv", "ranking_rank.tsv");
        assertTrue(n >= 750, "照合した件数: " + n);
    }
}
