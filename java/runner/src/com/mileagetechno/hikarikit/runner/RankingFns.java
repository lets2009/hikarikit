package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;
import static com.mileagetechno.hikarikit.runner.Args.strs;

import com.mileagetechno.hikarikit.ranking.Abc;
import com.mileagetechno.hikarikit.ranking.Rank;

/** ranking モジュール（hikarikit.ranking）の関数。python/runner/runner.py の表と同じ。 */
public final class RankingFns {
    private RankingFns() {
    }

    public static void register(Reg r) {
        r.add("ranking.rank.rank", "list:string enum enum", "list:string", a -> Rank.rank(strs(a, 0), i(a, 1), i(a, 2)));
        r.add("ranking.rank.rank_table", "table enum enum", "table", a -> Rank.rankTable(table(a, 0), i(a, 1), i(a, 2)));
        r.add("ranking.rank.top_n", "table int enum bool", "table", a -> Rank.topN(table(a, 0), i(a, 1), i(a, 2), b(a, 3)));
        r.add("ranking.rank.percent_rank", "list:string string int enum", "string",
                a -> Rank.percentRank(strs(a, 0), s(a, 1), i(a, 2), i(a, 3)));
        r.add("ranking.rank.deviation_score", "list:string int enum", "list:string",
                a -> Rank.deviationScore(strs(a, 0), i(a, 1), i(a, 2)));
        r.add("ranking.abc.classify", "table string", "table", a -> Abc.classify(table(a, 0), s(a, 1)));
        r.add("ranking.abc.summary", "table int enum", "table", a -> Abc.summary(table(a, 0), i(a, 1), i(a, 2)));
        r.add("ranking.abc.pareto_count", "list:string string", "int", a -> Abc.paretoCount(strs(a, 0), s(a, 1)));
    }
}
