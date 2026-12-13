package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;
import static com.mileagetechno.hikarikit.runner.Args.strs;

import com.mileagetechno.hikarikit.ratio.Rate;
import com.mileagetechno.hikarikit.ratio.Series;

/** ratio モジュール（hikarikit.ratio）の関数。python/runner/runner.py の表と同じ。 */
public final class RatioFns {
    private RatioFns() {
    }

    public static void register(Reg r) {
        r.add("ratio.rate.percent", "string string enum int enum", "string",
                a -> Rate.percent(s(a, 0), s(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("ratio.rate.share", "list:string int enum", "list:string", a -> Rate.share(strs(a, 0), i(a, 1), i(a, 2)));
        r.add("ratio.rate.share_fit", "list:string int", "list:string", a -> Rate.shareFit(strs(a, 0), i(a, 1)));
        r.add("ratio.rate.growth", "string string int enum", "string", a -> Rate.growth(s(a, 0), s(a, 1), i(a, 2), i(a, 3)));
        r.add("ratio.rate.achievement", "string string string int enum", "string",
                a -> Rate.achievement(s(a, 0), s(a, 1), s(a, 2), i(a, 3), i(a, 4)));
        r.add("ratio.rate.contribution", "list:string list:string enum int enum", "list:string",
                a -> Rate.contribution(strs(a, 0), strs(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("ratio.rate.series_change", "table int int enum", "table", a -> Rate.seriesChange(table(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("ratio.series.moving_average", "list:string int int int enum", "list:string",
                a -> Series.movingAverage(strs(a, 0), i(a, 1), i(a, 2), i(a, 3), i(a, 4)));
        r.add("ratio.series.cumulative", "list:string", "list:string", a -> Series.cumulative(strs(a, 0)));
        r.add("ratio.series.cumulative_share", "list:string int enum", "list:string",
                a -> Series.cumulativeShare(strs(a, 0), i(a, 1), i(a, 2)));
        r.add("ratio.series.index", "list:string int int enum", "list:string", a -> Series.index(strs(a, 0), i(a, 1), i(a, 2), i(a, 3)));
    }
}
