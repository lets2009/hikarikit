package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.allocate.Average;
import com.mileagetechno.hikarikit.allocate.Price;
import com.mileagetechno.hikarikit.allocate.Split;
import java.util.ArrayList;
import java.util.List;

/** allocate モジュール（hikarikit.allocate）の関数。 */
public final class AllocateFns {
    private AllocateFns() {
    }

    private static List<Long> longs(Object[] a, int k) {
        List<Long> out = new ArrayList<Long>();
        for (Object x : (List<?>) a[k]) {
            out.add((Long) x);
        }
        return out;
    }

    private static List<String> strings(Object[] a, int k) {
        List<String> out = new ArrayList<String>();
        for (Object x : (List<?>) a[k]) {
            out.add((String) x);
        }
        return out;
    }

    public static void register(Reg r) {
        r.add("allocate.split.by_ratio", "long list:long enum", "list:long",
                a -> Split.byRatio(l(a, 0), longs(a, 1), i(a, 2)));
        r.add("allocate.split.equal", "long int enum", "list:long", a -> Split.equal(l(a, 0), i(a, 1), i(a, 2)));
        r.add("allocate.split.discount", "list:long long enum", "list:long",
                a -> Split.discount(longs(a, 0), l(a, 1), i(a, 2)));
        r.add("allocate.split.tax_to_lines", "list:long int enum enum", "table",
                a -> Split.taxToLines(longs(a, 0), i(a, 1), i(a, 2), i(a, 3)));
        r.add("allocate.price.line_total", "string string enum", "long", a -> Price.lineTotal(s(a, 0), s(a, 1), i(a, 2)));
        r.add("allocate.price.apply_rate", "long string enum", "long", a -> Price.applyRate(l(a, 0), s(a, 1), i(a, 2)));
        r.add("allocate.price.discount", "long enum string enum", "long",
                a -> Price.discount(l(a, 0), i(a, 1), s(a, 2), i(a, 3)));
        r.add("allocate.price.margin_to_markup", "string int enum", "string",
                a -> Price.marginToMarkup(s(a, 0), i(a, 1), i(a, 2)));
        r.add("allocate.price.markup_to_margin", "string int enum", "string",
                a -> Price.markupToMargin(s(a, 0), i(a, 1), i(a, 2)));
        r.add("allocate.price.price_from_cost", "long enum string enum", "long",
                a -> Price.priceFromCost(l(a, 0), i(a, 1), s(a, 2), i(a, 3)));
        r.add("allocate.average.weighted", "list:string list:string int enum", "string",
                a -> Average.weighted(strings(a, 0), strings(a, 1), i(a, 2), i(a, 3)));
        r.add("allocate.average.moving", "table int enum", "table", a -> Average.moving(table(a, 0), i(a, 1), i(a, 2)));
        r.add("allocate.average.total", "table string int enum", "list:string",
                a -> Average.total(table(a, 0), s(a, 1), i(a, 2), i(a, 3)));
    }
}
