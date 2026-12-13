package com.mileagetechno.hikarikit.text;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.io.IOException;
import java.nio.charset.Charset;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

/** 全言語共通の正解表（tests/vectors/text_*.tsv）で照合する */
class TextVectorsTest {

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

    /** 成功なら結果、HikariKitTextException なら "!INVALID@位置" */
    static String run(Supplier<String> f) {
        try {
            return f.get();
        } catch (HikariKitTextException e) {
            return "!INVALID@" + e.getIndex();
        }
    }

    static void check(List<String> ng, String expect, String got, String label) {
        if (!expect.equals(got)) {
            ng.add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
        }
    }

    @Test
    void 全角から半角() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_hankaku.tsv")) {
            check(ng, r[2], Kana.toHankaku(r[0], Integer.parseInt(r[1])), "hankaku [" + r[0] + "] flags=" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 半角から全角() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_zenkaku.tsv")) {
            check(ng, r[2], Kana.toZenkaku(r[0], Integer.parseInt(r[1])), "zenkaku [" + r[0] + "] flags=" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void ひらがなとカタカナ() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_kana.tsv")) {
            check(ng, r[1], Kana.hiraganaToKatakana(r[0]), "hira→kata [" + r[0] + "]");
            check(ng, r[2], Kana.katakanaToHiragana(r[0]), "kata→hira [" + r[0] + "]");
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 全銀カナ() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_zengin.tsv")) {
            boolean ext = r[1].equals("1");
            check(ng, r[2], run(() -> Zengin.toZengin(r[0], ext)), "zengin [" + r[0] + "] ext=" + r[1]);
            check(ng, r[3], run(() -> hex(Zengin.toZenginBytes(r[0], ext))), "zenginBytes [" + r[0] + "]");
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 口座名義の略語() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_zengin_name.tsv")) {
            boolean ext = r[1].equals("1");
            check(ng, r[2], run(() -> Zengin.accountName(r[0], ext)), "accountName [" + r[0] + "] ext=" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void CP932() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : read("text_cp932.tsv")) {
            check(ng, r[1], String.valueOf(Cp932.findNonCp932(r[0])), "find [" + r[0] + "]");
            check(ng, r[2], Cp932.toCp932Safe(r[0]), "safe [" + r[0] + "]");
            check(ng, r[3], String.valueOf(Cp932.findNonCp932(Cp932.toCp932Safe(r[0]))), "safe→find [" + r[0] + "]");
            check(ng, String.valueOf(r[1].equals("-1")), String.valueOf(Cp932.isCp932(r[0])), "is [" + r[0] + "]");
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void CP932の表はJavaのMS932と一致する() {
        // Java の MS932 で「変換して読み戻して同じ」になる BMP の文字と、表が全部一致するか
        Charset ms932 = Charset.forName("MS932");
        List<String> ng = new ArrayList<>();
        for (int c = 0; c <= 0xFFFF; c++) {
            if (c >= 0xD800 && c <= 0xDFFF) {
                assertFalse(Cp932.isCp932Char(c));
                continue;
            }
            String s = String.valueOf((char) c);
            boolean roundTrip = ms932.newEncoder().canEncode(s)
                    && new String(s.getBytes(ms932), ms932).equals(s);
            if (roundTrip != Cp932.isCp932Char(c)) {
                ng.add(String.format(java.util.Locale.ROOT, "U+%04X 表=%s MS932=%s", c, Cp932.isCp932Char(c), roundTrip));
            }
        }
        assertTrue(ng.isEmpty(), () -> ng.size() + " 件\n" + String.join("\n", ng.subList(0, Math.min(30, ng.size()))));
    }

    @Test
    void その他() {
        // タブは TSV に書けないのでここで
        assertEquals(5, assertThrows(HikariKitTextException.class, () -> Zengin.toZengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false)).getIndex());
        // サロゲートペアを壊さない・位置はコードポイントで数える
        assertEquals("𠮷ABC", Kana.toHankaku("𠮷ＡＢＣ", Kana.ALL));
        assertEquals(2, assertThrows(HikariKitTextException.class, () -> Zengin.toZengin("ヤマ𠮷", false)).getIndex());
        assertEquals(2, Cp932.findNonCp932("あい𠮷う"));
        // 略語表
        assertEquals("ｶ", Zengin.findAbbreviation("株式会社").kana());
        assertEquals(Zengin.Category.BUSINESS, Zengin.findAbbreviation("生命保険").category());
        assertEquals(null, Zengin.findAbbreviation("株式"));
        assertEquals(64, Zengin.abbreviations().size());
        // 全銀の結果は必ず MS932 の 1 バイト文字
        byte[] b = Zengin.toZenginBytes("ヤマダ￥タロウ", true);
        assertArrayEquals(b, new String(b, Charset.forName("MS932")).replace('¥', '\\').getBytes(Charset.forName("MS932")));
        assertNotNull(Kana.toZenkaku("", Kana.ALL));
    }

    static String hex(byte[] b) {
        StringBuilder sb = new StringBuilder();
        for (byte x : b) {
            sb.append(String.format(java.util.Locale.ROOT, "%02X", x & 0xFF));
        }
        return sb.toString();
    }
}
