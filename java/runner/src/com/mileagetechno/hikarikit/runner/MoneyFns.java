package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.table;

import com.mileagetechno.hikarikit.money.KanjiNumbers;
import com.mileagetechno.hikarikit.money.Rounding;
import com.mileagetechno.hikarikit.money.Tax;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** money モジュールの関数。 */
public final class MoneyFns {
    private MoneyFns() {
    }

    private static Rounding mode(Object[] a, int k) {
        return Rounding.ofCode(i(a, k));
    }

    private static Object invoice(Object[] a) throws ProtocolException {
        Rounding md = mode(a, 2); // 列挙の番号が先（docs/boundary-rules.md の 4）
        List<Tax.Line> lines = new ArrayList<Tax.Line>();
        for (List<String> row : table(a, 0)) {
            if (row.size() != 2) {
                throw new ProtocolException("行は 税率|金額 の 2 列です");
            }
            long rate = Codec.cellLong(row.get(0));
            long amount = Codec.cellLong(row.get(1));
            // 税率が int に入らなくても範囲外（0〜100 の外）には変わりない
            int r = rate > Integer.MAX_VALUE ? Integer.MAX_VALUE : rate < Integer.MIN_VALUE ? Integer.MIN_VALUE : (int) rate;
            lines.add(new Tax.Line(r, amount));
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Tax.RateTotal t : Tax.invoice(lines, b(a, 1), md)) {
            out.add(Arrays.asList(String.valueOf(t.rate()), String.valueOf(t.net()), String.valueOf(t.tax()),
                    String.valueOf(t.gross())));
        }
        return out;
    }

    public static void register(Reg r) {
        r.add("money.tax.round", "long long enum", "long", a -> Tax.round(l(a, 0), l(a, 1), mode(a, 2)));
        r.add("money.tax.tax_of_net", "long int enum", "long", a -> Tax.taxOfNet(l(a, 0), i(a, 1), mode(a, 2)));
        r.add("money.tax.gross_of_net", "long int enum", "long", a -> Tax.grossOfNet(l(a, 0), i(a, 1), mode(a, 2)));
        r.add("money.tax.tax_in_gross", "long int enum", "long", a -> Tax.taxInGross(l(a, 0), i(a, 1), mode(a, 2)));
        r.add("money.tax.net_of_gross", "long int enum", "long", a -> Tax.netOfGross(l(a, 0), i(a, 1), mode(a, 2)));
        r.add("money.tax.invoice", "table bool enum", "table", MoneyFns::invoice);
        r.add("money.kanji_numbers.to_kanji", "long", "string", a -> KanjiNumbers.toKanji(l(a, 0)));
        r.add("money.kanji_numbers.to_daiji", "long", "string", a -> KanjiNumbers.toDaiji(l(a, 0)));
        r.add("money.kanji_numbers.receipt_amount", "long", "string", a -> KanjiNumbers.receiptAmount(l(a, 0)));
        r.add("money.kanji_numbers.with_commas", "long", "string", a -> KanjiNumbers.withCommas(l(a, 0)));
    }
}
