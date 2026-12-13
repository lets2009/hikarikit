package com.mileagetechno.hikarikit.money;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

/** 全言語共通の正解表（tests/vectors/money_*.tsv）で照合する */
class MoneyVectorsTest {

    static List<String[]> read(String name) throws IOException {
        String dir = System.getProperty("hikarikit.vectors", "../tests/vectors");
        List<String[]> rows = new ArrayList<>();
        boolean header = true;
        for (String line : Files.readAllLines(Paths.get(dir, name), StandardCharsets.UTF_8)) {
            if (line.startsWith("#")) {
                continue;
            }
            if (header) {
                header = false;
                continue;
            }
            rows.add(line.split("\t", -1));
        }
        return rows;
    }

    static String run(Supplier<Object> f) {
        try {
            return String.valueOf(f.get());
        } catch (HikariKitMoneyException e) {
            return "!INVALID";
        }
    }

    static void check(List<String> ng, String expect, String got, String label) {
        if (!expect.equals(got)) {
            ng.add(label + " 期待=" + expect + " 結果=" + got);
        }
    }

    @Test
    void 端数処理() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("money_round.tsv")) {
            for (int m = 0; m < 4; m++) {
                Rounding mode = Rounding.ofCode(m);
                check(ng, r[2 + m], run(() -> Tax.round(Long.parseLong(r[0]), Long.parseLong(r[1]), mode)),
                        "round " + r[0] + "/" + r[1] + " " + mode);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 外税() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("money_tax.tsv")) {
            for (int m = 0; m < 4; m++) {
                Rounding mode = Rounding.ofCode(m);
                long net = Long.parseLong(r[0]);
                int rate = Integer.parseInt(r[1]);
                check(ng, r[2 + m], run(() -> Tax.taxOfNet(net, rate, mode)), "tax " + net + " " + rate + "% " + mode);
                if (!r[2 + m].startsWith("!")) {
                    check(ng, String.valueOf(net + Long.parseLong(r[2 + m])),
                            run(() -> Tax.grossOfNet(net, rate, mode)), "gross " + net);
                }
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 内税() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("money_tax_included.tsv")) {
            for (int m = 0; m < 4; m++) {
                Rounding mode = Rounding.ofCode(m);
                long gross = Long.parseLong(r[0]);
                int rate = Integer.parseInt(r[1]);
                check(ng, r[2 + m], run(() -> Tax.taxInGross(gross, rate, mode)), "taxIn " + gross + " " + rate + "% " + mode);
                if (!r[2 + m].startsWith("!")) {
                    check(ng, String.valueOf(gross - Long.parseLong(r[2 + m])),
                            run(() -> Tax.netOfGross(gross, rate, mode)), "net " + gross);
                }
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void インボイス() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("money_invoice.tsv")) {
            List<Tax.Line> lines = new ArrayList<>();
            for (String p : r[0].split(";")) {
                if (!p.isEmpty()) {
                    String[] x = p.split(":");
                    lines.add(new Tax.Line(Integer.parseInt(x[0]), Long.parseLong(x[1])));
                }
            }
            boolean inclusive = r[1].equals("1");
            Rounding mode = Rounding.ofCode(Integer.parseInt(r[2]));
            check(ng, r[3], run(() -> {
                List<String> parts = new ArrayList<>();
                for (Tax.RateTotal t : Tax.invoice(lines, inclusive, mode)) {
                    parts.add(t.rate() + ":" + t.net() + ":" + t.tax() + ":" + t.gross());
                }
                return String.join(";", parts);
            }), "invoice [" + r[0] + "] inclusive=" + r[1] + " mode=" + r[2]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 漢数字と大字() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("money_kanji.tsv")) {
            long n = Long.parseLong(r[0]);
            check(ng, r[1], run(() -> KanjiNumbers.toKanji(n)), "kanji " + n);
            check(ng, r[2], run(() -> KanjiNumbers.toDaiji(n)), "daiji " + n);
            check(ng, r[3], run(() -> KanjiNumbers.receiptAmount(n)), "receipt " + n);
        }
        for (String[] r : read("money_commas.tsv")) {
            check(ng, r[1], run(() -> KanjiNumbers.withCommas(Long.parseLong(r[0]))), "commas " + r[0]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void その他() {
        assertThrows(HikariKitMoneyException.class, () -> Rounding.ofCode(4));
        assertThrows(HikariKitMoneyException.class, () -> Tax.round(1, 0, Rounding.DOWN));
        assertEquals(-2, Tax.round(-3, 2, Rounding.HALF_UP));
        // 端数処理の境目: 大きな数でも桁あふれしない
        assertEquals(Long.MAX_VALUE / 2 + 1, Tax.round(Long.MAX_VALUE, 2, Rounding.HALF_UP));
    }
}
