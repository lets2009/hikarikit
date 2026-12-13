package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.stats.Stats;

/** stats モジュール（hikarikit.stats）の関数。 */
public final class StatsFns {
    private StatsFns() {
    }

    public static void register(Reg r) {
        r.add("stats.basic.count", "list:string", "int", a -> Stats.count(Args.strs(a, 0)));
        r.add("stats.basic.sum", "list:string", "string", a -> Stats.sum(Args.strs(a, 0)));
        r.add("stats.basic.min", "list:string", "string", a -> Stats.min(Args.strs(a, 0)));
        r.add("stats.basic.max", "list:string", "string", a -> Stats.max(Args.strs(a, 0)));
        r.add("stats.basic.range", "list:string", "string", a -> Stats.range(Args.strs(a, 0)));
        r.add("stats.basic.mean", "list:string int enum", "string", a -> Stats.mean(Args.strs(a, 0), i(a, 1), i(a, 2)));
        r.add("stats.basic.median", "list:string int enum", "string", a -> Stats.median(Args.strs(a, 0), i(a, 1), i(a, 2)));
        r.add("stats.basic.mode", "list:string enum", "string", a -> Stats.mode(Args.strs(a, 0), i(a, 1)));
        r.add("stats.basic.modes", "list:string", "list:string", a -> Stats.modes(Args.strs(a, 0)));
        r.add("stats.basic.quantile", "list:string string enum int enum", "string",
                a -> Stats.quantile(Args.strs(a, 0), s(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("stats.basic.iqr", "list:string enum int enum", "string",
                a -> Stats.iqr(Args.strs(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("stats.basic.variance", "list:string enum int enum", "string",
                a -> Stats.variance(Args.strs(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("stats.basic.stddev", "list:string enum int enum", "string",
                a -> Stats.stddev(Args.strs(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("stats.basic.covariance", "list:string list:string enum int enum", "string",
                a -> Stats.covariance(Args.strs(a, 0), Args.strs(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("stats.basic.weighted_mean", "list:string list:string int enum", "string",
                a -> Stats.weightedMean(Args.strs(a, 0), Args.strs(a, 1), i(a, 2), i(a, 3)));
        r.add("stats.basic.sqrt", "string int enum", "string", a -> Stats.sqrt(s(a, 0), i(a, 1), i(a, 2)));
        r.add("stats.basic.round", "string int enum", "string", a -> Stats.round(s(a, 0), i(a, 1), i(a, 2)));
    }
}
