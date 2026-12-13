package com.mileagetechno.hikarikit.nayose;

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

/** 全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する */
class NayoseVectorsTest {

    static List<String[]> read(String name) throws IOException {
        String dir = System.getProperty("hikarikit.vectors", "../tests/vectors");
        List<String[]> rows = new ArrayList<>();
        boolean header = true;
        for (String line : Files.readAllLines(Paths.get(dir, name), StandardCharsets.UTF_8)) {
            if (line.startsWith("#") || line.isEmpty()) {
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

    /** 成功なら結果、HikariKitNayoseException なら "!INVALID" */
    static String run(Supplier<String> f) {
        try {
            return f.get();
        } catch (HikariKitNayoseException e) {
            return "!INVALID";
        }
    }

    static void check(List<String> ng, String expect, String got, String label) {
        if (!expect.equals(got)) {
            ng.add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
        }
    }

    static void done(List<String> ng, int count) {
        assertTrue(count > 0);
        assertTrue(ng.isEmpty(), () -> ng.size() + " 件の不一致\n" + String.join("\n", ng.subList(0, Math.min(ng.size(), 20))));
    }

    @Test
    void 定数() {
        assertEquals(63, Nayose.STANDARD);
        assertEquals(255, Nayose.LOOSE);
        assertEquals(Nayose.WIDTH | Nayose.COMPAT | Nayose.KANJI | Nayose.SPACE | Nayose.CASE | Nayose.HYPHEN, Nayose.STANDARD);
        assertEquals(Nayose.STANDARD | Nayose.SYMBOL | Nayose.KANA_LOOSE, Nayose.LOOSE);
    }

    @Test
    void テキストのそろえ() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String file : new String[] {"nayose_text.tsv", "nayose_text_table.tsv"}) {
            for (String[] r : read(file)) {
                n++;
                check(ng, r[2], run(() -> Nayose.normalizeText(r[0], Integer.parseInt(r[1]))), file + " [" + r[0] + "] flags=" + r[1]);
            }
        }
        done(ng, n);
    }

    @Test
    void 標準の漢字() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_kanji.tsv")) {
            n++;
            check(ng, r[1], Nayose.standardKanji(r[0]), "kanji [" + r[0] + "]");
        }
        done(ng, n);
    }

    @Test
    void 会社名() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_company.tsv")) {
            n++;
            check(ng, r[3], run(() -> Nayose.normalizeCompany(r[0], Integer.parseInt(r[1]), Integer.parseInt(r[2]))),
                    "company [" + r[0] + "] flags=" + r[1] + " mode=" + r[2]);
        }
        done(ng, n);
    }

    @Test
    void 法人格の分解() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_company_parts.tsv")) {
            n++;
            CompanyParts p = Nayose.companyParts(r[0]);
            check(ng, r[1] + "\t" + r[2] + "\t" + r[3], p.getType() + "\t" + p.getPosition() + "\t" + p.getBody(), "parts [" + r[0] + "]");
        }
        done(ng, n);
    }

    @Test
    void 氏名() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_person.tsv")) {
            n++;
            check(ng, r[2], run(() -> Nayose.normalizePerson(r[0], Integer.parseInt(r[1]))), "person [" + r[0] + "] flags=" + r[1]);
        }
        done(ng, n);
    }

    @Test
    void 読みのカナ() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_kana.tsv")) {
            n++;
            check(ng, r[2], run(() -> Nayose.normalizeKana(r[0], Integer.parseInt(r[1]))), "kana [" + r[0] + "] flags=" + r[1]);
        }
        done(ng, n);
    }

    @Test
    void 住所() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : read("nayose_address.tsv")) {
            n++;
            check(ng, r[2], run(() -> Nayose.normalizeAddress(r[0], Integer.parseInt(r[1]))), "address [" + r[0] + "] flags=" + r[1]);
        }
        done(ng, n);
    }

    @Test
    void 範囲外はエラー() {
        assertThrows(HikariKitNayoseException.class, () -> Nayose.normalizeText("a", -1));
        assertThrows(HikariKitNayoseException.class, () -> Nayose.normalizeText("a", 256));
        assertThrows(HikariKitNayoseException.class, () -> Nayose.normalizeCompany("a", 0, 3));
        assertThrows(HikariKitNayoseException.class, () -> Nayose.normalizeCompany("a", 0, -1));
        assertEquals("", Nayose.normalizeText("", 255));
    }

    @Test
    void タブと改行も空白として取り除く() {
        assertEquals("山田太郎花子", Nayose.normalizeText("山田\t太郎\n花子", Nayose.SPACE));
        assertEquals("山田 太郎", Nayose.normalizePerson("\t山田 太郎\r\n", 0));
    }
}
