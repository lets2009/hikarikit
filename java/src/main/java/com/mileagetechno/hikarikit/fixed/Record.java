package com.mileagetechno.hikarikit.fixed;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Table;
import com.mileagetechno.hikarikit.encoding.Cp932;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 固定長のレコード（説明書_固定長モジュール.md）。位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。
 * 項目の定義（spec）は {@code 名前:位置:長さ:種類} を {@code ,} でつなぐ（位置は 1 始まり。種類 X 半角・M 全角・C 混在・9 数字・
 * S 符号つき数字。名前が {@code _} で始まる項目は読み飛ばす）。
 */
public final class Record {
    private Record() {
    }

    private static final int MAX_FIELDS = 1000;

    /** 項目の定義 1 つ。 */
    private static final class Field {
        final String name;
        final int pos;
        final int len;
        final char kind;

        Field(String name, int pos, int len, char kind) {
            this.name = name;
            this.pos = pos;
            this.len = len;
            this.kind = kind;
        }
    }

    private static boolean al(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z');
    }

    private static boolean isName(String n) {
        if (n.isEmpty() || !(al(n.charAt(0)) || n.charAt(0) == '_')) {
            return false;
        }
        for (int i = 0; i < n.length(); i++) {
            char c = n.charAt(i);
            if (!(al(c) || (c >= '0' && c <= '9') || c == '_')) {
                return false;
            }
        }
        return true;
    }

    private static boolean digits(String x) {
        if (x.isEmpty()) {
            return false;
        }
        for (int i = 0; i < x.length(); i++) {
            if (x.charAt(i) < '0' || x.charAt(i) > '9') {
                return false;
            }
        }
        return true;
    }

    /** 項目の定義を読む。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。 */
    private static List<Field> parseSpec(String spec) {
        if (spec.isEmpty()) {
            throw HikariKitError.invalid("1", "不正な値です", FixedErrorCodes.SPEC_EMPTY);
        }
        String[] items = spec.split(",", -1);
        if (items.length > MAX_FIELDS) {
            throw HikariKitError.range("項目が多すぎます", FixedErrorCodes.TOO_MANY_FIELDS);
        }
        List<Field> out = new ArrayList<Field>();
        Set<String> names = new HashSet<String>();
        for (int n = 1; n <= items.length; n++) {
            String[] p = items[n - 1].split(":", -1);
            if (p.length != 4 || !isName(p[0]) || !(p[3].equals("X") || p[3].equals("M") || p[3].equals("C")
                    || p[3].equals("9") || p[3].equals("S"))) {
                throw HikariKitError.invalid(Integer.toString(n), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
            }
            for (int k = 1; k <= 2; k++) {
                if (!digits(p[k]) || p[k].length() > 9) {
                    throw HikariKitError.invalid(Integer.toString(n), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
                }
            }
            int pos = Integer.parseInt(p[1]);
            int ln = Integer.parseInt(p[2]);
            if (pos < 1 || ln < 1) {
                throw HikariKitError.invalid(Integer.toString(n), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
            }
            if ((long) pos + ln - 1 > Width.MAX_WIDTH) {
                throw HikariKitError.range("レコードが長すぎます", FixedErrorCodes.RECORD_TOO_LONG);
            }
            char kind = p[3].charAt(0);
            if (kind == 'M' && ln % 2 != 0) {
                throw HikariKitError.invalid(Integer.toString(n), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
            }
            if (p[0].charAt(0) != '_') {
                if (names.contains(p[0])) {
                    throw HikariKitError.invalid(Integer.toString(n), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
                }
                names.add(p[0]);
            }
            out.add(new Field(p[0], pos, ln, kind));
        }
        // 開始位置・終わり・番号の順に並べ、隣どうしの重なりを調べる（重なりは後ろの項目の番号）
        final int[][] spans = new int[out.size()][];
        for (int i = 0; i < spans.length; i++) {
            Field f = out.get(i);
            spans[i] = new int[] {f.pos, f.pos + f.len - 1, i + 1};
        }
        Arrays.sort(spans, new Comparator<int[]>() {
            @Override
            public int compare(int[] a, int[] b) {
                for (int k = 0; k < 2; k++) {
                    if (a[k] != b[k]) {
                        return a[k] < b[k] ? -1 : 1;
                    }
                }
                return Integer.compare(a[2], b[2]); // 項目の番号は重ならない
            }
        });
        for (int i = 0; i + 1 < spans.length; i++) {
            int[] a = spans[i];
            int[] b = spans[i + 1];
            if (b[0] <= a[1]) {
                throw HikariKitError.invalid(Integer.toString(Math.max(a[2], b[2])), "不正な値です", FixedErrorCodes.BAD_FIELD_DEFINITION);
            }
        }
        return out;
    }

    private static int recLen(List<Field> fields) {
        int m = 0;
        for (Field f : fields) {
            m = Math.max(m, f.pos + f.len - 1);
        }
        return m;
    }

    /** 右の指定文字を取り除く。 */
    private static String rstrip(StringBuilder sb, int ch) {
        int end = sb.length();
        while (end > 0 && sb.charAt(end - 1) == ch) {
            end--;
        }
        return sb.substring(0, end);
    }

    /** バイト列 → 値。形が合わなければ !PARSE。 */
    private static String decodeField(byte[] data, int from, int len, char kind) {
        byte[] raw = Arrays.copyOfRange(data, from, from + len);
        StringBuilder sb = new StringBuilder();
        boolean allSingle = true;
        boolean allDouble = true;
        int i = 0;
        while (i < raw.length) {
            Cp932.At a = Cp932.decodeAt(raw, i);
            if (a.cp < 0) {
                throw HikariKitError.parse("CP932 として読めません", null, FixedErrorCodes.BAD_CP932_BYTES);
            }
            if (a.len != 1) {
                allSingle = false;
            }
            if (a.len != 2) {
                allDouble = false;
            }
            sb.appendCodePoint(a.cp);
            i += a.len;
        }
        if (kind == 'X') {
            if (!allSingle) {
                throw HikariKitError.parse("半角の項目に全角があります", null, FixedErrorCodes.FIELD_KIND_MISMATCH);
            }
            return rstrip(sb, ' ');
        }
        if (kind == 'M') {
            if (!allDouble) {
                throw HikariKitError.parse("全角の項目に半角があります", null, FixedErrorCodes.FIELD_KIND_MISMATCH);
            }
            return rstrip(sb, 0x3000);
        }
        if (kind == 'C') {
            return rstrip(sb, ' ');
        }
        for (byte b : raw) {
            if ((b & 0xFF) >= 0x80) {
                throw HikariKitError.parse("数字の項目に半角英数以外があります", null, FixedErrorCodes.NOT_A_NUMBER);
            }
        }
        String t = new String(raw, java.nio.charset.StandardCharsets.ISO_8859_1);
        boolean blank = true;
        for (int k = 0; k < t.length(); k++) {
            if (t.charAt(k) != ' ') {
                blank = false;
            }
        }
        if (blank) {
            return "";
        }
        // 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
        boolean neg = false;
        if (kind == 'S' && (t.charAt(0) == '-' || t.charAt(0) == '+')) {
            neg = t.charAt(0) == '-';
            t = t.substring(1);
        }
        if (!digits(t)) {
            throw HikariKitError.parse("数字の項目が数字ではありません", null, FixedErrorCodes.NOT_A_NUMBER);
        }
        int z = 0;
        while (z < t.length() && t.charAt(z) == '0') {
            z++;
        }
        t = z == t.length() ? "0" : t.substring(z);
        return neg && !t.equals("0") ? "-" + t : t;
    }

    private static List<List<String>> splitBytes(byte[] data, String spec) {
        List<Field> fields = parseSpec(spec);
        if (data.length != recLen(fields)) {
            throw HikariKitError.parse("レコードの長さが定義と違います", null, FixedErrorCodes.RECORD_LENGTH_MISMATCH);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Field f : fields) {
            if (f.name.charAt(0) == '_') {
                continue;
            }
            List<String> row = new ArrayList<String>(2);
            row.add(f.name);
            row.add(decodeField(data, f.pos - 1, f.len, f.kind));
            out.add(row);
        }
        return out;
    }

    private static byte[] lineBytes(String line) {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        int i = 0;
        int pos = 0;
        while (i < line.length()) {
            int cp = line.codePointAt(i);
            i += Character.charCount(cp);
            byte[] b = Cp932.encodeChar(cp);
            if (b == null) {
                throw HikariKitError.invalid(Integer.toString(pos), "不正な値です", FixedErrorCodes.CHAR_NOT_IN_CP932);
            }
            out.write(b, 0, b.length);
            pos++;
        }
        return out.toByteArray();
    }

    /** 値 → ちょうど len バイト。 */
    private static byte[] encodeField(String name, String value, int len, char kind) {
        byte[] b;
        try {
            b = lineBytes(value);
        } catch (HikariKitError e) {
            throw HikariKitError.invalid(name, "不正な値です", e.getErrorCode());
        }
        byte[] pad;
        int chars = value.codePointCount(0, value.length());
        if (kind == 'X') {
            for (byte x : b) {
                int u = x & 0xFF;
                if (u >= 0x80 && !(u >= 0xA1 && u <= 0xDF)) {
                    throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_KIND_MISMATCH);
                }
            }
            pad = new byte[] {' '}; // 半角（1 バイトの文字）だけを上で確かめたので、バイト数は文字数に等しい
        } else if (kind == 'M') {
            if (b.length != 2 * chars) {
                throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_KIND_MISMATCH);
            }
            pad = Cp932.encodeChar(0x3000);
        } else if (kind == 'C') {
            pad = new byte[] {' '};
        } else {
            if (value.isEmpty()) {
                byte[] sp = new byte[len];
                Arrays.fill(sp, (byte) ' ');
                return sp;
            }
            String t = value;
            boolean neg = false;
            if (kind == 'S' && t.charAt(0) == '-') {
                neg = true;
                t = t.substring(1);
            }
            if (!digits(t)) {
                throw HikariKitError.invalid(name, "不正な値です", FixedErrorCodes.VALUE_NOT_A_NUMBER);
            }
            int z = 0;
            while (z < t.length() && t.charAt(z) == '0') {
                z++;
            }
            t = z == t.length() ? "0" : t.substring(z);
            if (t.equals("0")) {
                neg = false;
            }
            int digitLen = t.length() + (neg ? 1 : 0);
            if (digitLen > len) {
                throw HikariKitError.range("桁があふれます", FixedErrorCodes.DIGITS_OVERFLOW);
            }
            StringBuilder sb = new StringBuilder(len);
            if (neg) {
                sb.append('-');
            }
            for (int k = digitLen; k < len; k++) {
                sb.append('0');
            }
            sb.append(t);
            return sb.toString().getBytes(java.nio.charset.StandardCharsets.US_ASCII);
        }
        if (b.length > len) {
            throw HikariKitError.range("項目の長さを超えています", FixedErrorCodes.VALUE_TOO_LONG);
        }
        byte[] out = new byte[len];
        System.arraycopy(b, 0, out, 0, b.length);
        int off = b.length;
        for (int k = 0; k < (len - b.length) / pad.length; k++) {
            System.arraycopy(pad, 0, out, off, pad.length);
            off += pad.length;
        }
        return out;
    }

    private static byte[] joinBytes(String spec, List<List<String>> table) {
        Table.needColumns(table, 2); // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
        List<Field> fields = parseSpec(spec);
        Map<String, String> vals = new LinkedHashMap<String, String>();
        for (List<String> row : table) {
            if (vals.containsKey(row.get(0))) {
                throw HikariKitError.invalid(row.get(0), "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH);
            }
            vals.put(row.get(0), row.get(1));
        }
        Set<String> names = new HashSet<String>();
        for (Field f : fields) {
            if (f.name.charAt(0) != '_') {
                names.add(f.name);
            }
        }
        for (String k : vals.keySet()) {
            if (!names.contains(k)) {
                throw HikariKitError.invalid(k, "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH);
            }
        }
        byte[] buf = new byte[recLen(fields)];
        Arrays.fill(buf, (byte) ' ');
        for (Field f : fields) {
            if (f.name.charAt(0) == '_') {
                continue;
            }
            String v = vals.get(f.name);
            if (v == null) {
                throw HikariKitError.invalid(f.name, "不正な値です", FixedErrorCodes.FIELD_NAME_MISMATCH);
            }
            byte[] enc = encodeField(f.name, v, f.len, f.kind);
            System.arraycopy(enc, 0, buf, f.pos - 1, f.len);
        }
        return buf;
    }

    /** レコードの長さ（バイト。項目の終わりの最大の位置）。 */
    public static long recordLength(String spec) {
        try {
            return implRecordLength(spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_RECORD_LENGTH, new Object[] {spec});
        }
    }

    private static long implRecordLength(String spec) {
        return recLen(parseSpec(spec));
    }

    /**
     * 1 行（文字列）を項目に切る → 行 {名前, 値} の表（名前が {@code _} で始まる項目は含めない）。
     * CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。
     */
    public static List<List<String>> split(String line, String spec) {
        try {
            return implSplit(line, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_SPLIT, new Object[] {line, spec});
        }
    }

    private static List<List<String>> implSplit(String line, String spec) {
        parseSpec(spec);
        return splitBytes(lineBytes(line), spec);
    }

    /** 1 レコード（CP932 のバイト列）を項目に切る。 */
    public static List<List<String>> splitHex(byte[] data, String spec) {
        try {
            return implSplitHex(data, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_SPLIT_HEX, new Object[] {data, spec});
        }
    }

    private static List<List<String>> implSplitHex(byte[] data, String spec) {
        return splitBytes(data, spec);
    }

    /** 項目の表（行 {名前, 値}）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。 */
    public static byte[] joinHex(String spec, List<List<String>> table) {
        try {
            return implJoinHex(spec, table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_JOIN_HEX, new Object[] {spec, table});
        }
    }

    private static byte[] implJoinHex(String spec, List<List<String>> table) {
        return joinBytes(spec, table);
    }

    /** 項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。 */
    public static String join(String spec, List<List<String>> table) {
        try {
            return implJoin(spec, table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, FixedErrorCodes.LOOK_RECORD_JOIN, new Object[] {spec, table});
        }
    }

    private static String implJoin(String spec, List<List<String>> table) {
        byte[] b = joinBytes(spec, table);
        StringBuilder out = new StringBuilder();
        int i = 0;
        while (i < b.length) {
            Cp932.At a = Cp932.decodeAt(b, i);
            if (a.cp < 0) {
                throw HikariKitError.invalidMsg("CP932 として読み戻せません");
            }
            out.appendCodePoint(a.cp);
            i += a.len;
        }
        return out.toString();
    }
}
