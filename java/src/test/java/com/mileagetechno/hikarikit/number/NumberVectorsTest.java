package com.mileagetechno.hikarikit.number;

import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 全言語共通の正解表（tests/vectors/number_*.tsv）で照合する */
class NumberVectorsTest {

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

    static boolean valid(String kind, String s) {
        switch (kind) {
            case "mynumber": return CheckDigits.isValidMyNumber(s);
            case "corporate": return CheckDigits.isValidCorporateNumber(s);
            case "invoice": return CheckDigits.isValidInvoiceNumber(s);
            case "gtin": return CheckDigits.isValidGtin(s);
            case "luhn": return CheckDigits.isValidLuhn(s);
            default: throw new IllegalArgumentException(kind);
        }
    }

    static String check(String kind, String body) {
        try {
            switch (kind) {
                case "mynumber": return String.valueOf(CheckDigits.myNumberCheckDigit(body));
                case "corporate": return String.valueOf(CheckDigits.corporateNumberCheckDigit(body));
                case "gtin": return String.valueOf(CheckDigits.gtinCheckDigit(body));
                case "luhn": return String.valueOf(CheckDigits.luhnCheckDigit(body));
                default: throw new IllegalArgumentException(kind);
            }
        } catch (HikariKitNumberException e) {
            return "!INVALID";
        }
    }

    @Test
    void 番号の検査() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("number_valid.tsv")) {
            String got = valid(r[0], r[1]) ? "1" : "0";
            if (!got.equals(r[2])) {
                ng.add(r[0] + " [" + r[1] + "] 期待=" + r[2] + " 結果=" + got);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 検査用数字の計算() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("number_check.tsv")) {
            String got = check(r[0], r[1]);
            if (!got.equals(r[2])) {
                ng.add(r[0] + " [" + r[1] + "] 期待=" + r[2] + " 結果=" + got);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 正規化() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("number_normalize.tsv")) {
            String got = CheckDigits.normalize(r[0]);
            if (!got.equals(r[1])) {
                ng.add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    static String fmt(java.util.function.Supplier<String> f) {
        try {
            return f.get();
        } catch (HikariKitNumberException e) {
            return "!INVALID";
        }
    }

    @Test
    void 電話番号() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("number_phone.tsv")) {
            String got = fmt(() -> PhoneNumbers.formatPhone(r[0]));
            if (!got.equals(r[1])) {
                ng.add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
            }
            if (PhoneNumbers.isValidPhone(r[0]) == r[1].startsWith("!")) {
                ng.add("isValidPhone [" + r[0] + "]");
            }
            n++;
        }
        assertTrue(n > 400);
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 郵便番号() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("number_postal.tsv")) {
            String got = fmt(() -> PhoneNumbers.formatPostalCode(r[0]));
            if (!got.equals(r[1])) {
                ng.add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void nullは偽() {
        assertTrue(!CheckDigits.isValidMyNumber(null) && !CheckDigits.isValidCorporateNumber(null)
                && !CheckDigits.isValidInvoiceNumber(null) && !CheckDigits.isValidGtin(null) && !CheckDigits.isValidLuhn(null));
        assertNull(CheckDigits.normalize(null));
        assertTrue(!PhoneNumbers.isValidPhone(null));
        assertTrue(CheckDigits.isValidInvoiceNumber(CheckDigits.normalize("Ｔ７０００－０１２０－５０００２")));
    }
}
