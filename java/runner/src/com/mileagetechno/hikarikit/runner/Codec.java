package com.mileagetechno.hikarikit.runner;

import com.mileagetechno.hikarikit.ComErrorCodes;
import java.time.DateTimeException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/** 値の読み書き（docs/runner-protocol.md「値の書き方」）。 */
final class Codec {
    static final String NULL = "!NULL";

    private Codec() {
    }

    static String unescape(String s) {
        if (s.indexOf('\\') < 0) {
            return s;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length() && "tnr\\".indexOf(s.charAt(i + 1)) >= 0) {
                char n = s.charAt(i + 1);
                sb.append(n == 't' ? '\t' : n == 'n' ? '\n' : n == 'r' ? '\r' : '\\');
                i++;
            } else {
                sb.append(c);
            }
        }
        return sb.toString();
    }

    static String escape(String s) {
        return s.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
    }

    /** 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る。要素の「\」はまだ外さない。 */
    static List<String> splitUnescaped(String s, char sep) {
        List<String> parts = new ArrayList<String>();
        StringBuilder cur = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length()) {
                cur.append(s, i, i + 2);
                i += 2;
            } else if (c == sep) {
                parts.add(cur.toString());
                cur.setLength(0);
                i++;
            } else {
                cur.append(c);
                i++;
            }
        }
        parts.add(cur.toString());
        return parts;
    }

    static String cellUnescape(String s) {
        StringBuilder sb = new StringBuilder();
        int i = 0;
        while (i < s.length()) {
            char c = s.charAt(i);
            if (c == '\\' && i + 1 < s.length() && ";|\\tnr".indexOf(s.charAt(i + 1)) >= 0) {
                char n = s.charAt(i + 1);
                sb.append(n == 't' ? '\t' : n == 'n' ? '\n' : n == 'r' ? '\r' : n);
                i += 2;
            } else {
                sb.append(c);
                i++;
            }
        }
        return sb.toString();
    }

    static String cellEscape(String s) {
        return s.replace("\\", "\\\\").replace(";", "\\;").replace("|", "\\|")
                .replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");
    }

    static List<List<String>> parseTable(String s) {
        List<List<String>> rows = new ArrayList<List<String>>();
        if (s.isEmpty()) {
            return rows;
        }
        for (String r : splitUnescaped(s, ';')) {
            List<String> cells = new ArrayList<String>();
            for (String c : splitUnescaped(r, '|')) {
                cells.add(cellUnescape(c));
            }
            rows.add(cells);
        }
        return rows;
    }

    static String formatTable(List<List<String>> rows) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < rows.size(); i++) {
            if (i > 0) {
                sb.append(';');
            }
            List<String> r = rows.get(i);
            for (int j = 0; j < r.size(); j++) {
                if (j > 0) {
                    sb.append('|');
                }
                sb.append(cellEscape(r.get(j)));
            }
        }
        return sb.toString();
    }

    /** インボイスの欄の整数（税率・金額）。ASCII の -?[0-9]+ で 64 ビットに入るものだけ。外は !INVALID。 */
    static long cellLong(String s) {
        if (!isInt(s)) {
            throw new Err("!INVALID", "[HK-MONEY-0006] 税率・金額が整数ではありません: " + (s.length() > 40 ? s.substring(0, 40) : s));
        }
        try {
            return Long.parseLong(s);
        } catch (NumberFormatException e) {
            throw new Err("!INVALID", "[HK-MONEY-0006] 税率・金額が整数ではありません: " + (s.length() > 40 ? s.substring(0, 40) : s));
        }
    }

    private static boolean isInt(String s) {
        int st = s.startsWith("-") ? 1 : 0;
        if (s.length() == st) {
            return false;
        }
        for (int i = st; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    private static boolean isDateShape(String s) {
        if (s.length() != 10 || s.charAt(4) != '-' || s.charAt(7) != '-') {
            return false;
        }
        for (int i = 0; i < 10; i++) {
            if (i != 4 && i != 7 && (s.charAt(i) < '0' || s.charAt(i) > '9')) {
                return false;
            }
        }
        return true;
    }

    private static int hex(char c) throws ProtocolException {
        if (c >= '0' && c <= '9') {
            return c - '0';
        }
        if (c >= 'a' && c <= 'f') {
            return c - 'a' + 10;
        }
        throw new ProtocolException("16 進（小文字・偶数桁）ではありません");
    }

    /** 型 t（int long string bool date enum bytes table list:型）の文字列を値にする。 */
    static Object parse(String t, String s) throws ProtocolException {
        if (t.startsWith("list:")) {
            List<Object> out = new ArrayList<Object>();
            if (s.isEmpty()) {
                return out;
            }
            for (String x : splitUnescaped(s, '|')) {
                out.add(parse(t.substring(5), cellUnescape(x)));
            }
            return out;
        }
        if (t.equals("int") || t.equals("enum")) {
            if (!isInt(s)) {
                throw new ProtocolException("整数ではありません: " + s);
            }
            try {
                return Integer.valueOf(Integer.parseInt(s));
            } catch (NumberFormatException e) {
                throw new ProtocolException("32 ビットに入らない整数です: " + s);
            }
        }
        if (t.equals("long")) {
            if (!isInt(s)) {
                throw new ProtocolException("整数ではありません: " + s);
            }
            try {
                return Long.valueOf(Long.parseLong(s));
            } catch (NumberFormatException e) {
                throw new ProtocolException("64 ビットに入らない整数です: " + s);
            }
        }
        if (t.equals("string")) {
            return unescape(s);
        }
        if (t.equals("bool")) {
            if (!s.equals("true") && !s.equals("false")) {
                throw new ProtocolException("true / false ではありません: " + s);
            }
            return Boolean.valueOf(s.equals("true"));
        }
        if (t.equals("date")) {
            if (!isDateShape(s)) {
                throw new ProtocolException("日付（YYYY-MM-DD）ではありません: " + s);
            }
            try {
                LocalDate d = LocalDate.parse(s);
                if (d.getYear() < 1) {
                    throw new Err("!INVALID", "[" + ComErrorCodes.NO_SUCH_DATE + "] 存在しない日付です: " + s);
                }
                return d;
            } catch (DateTimeException e) {
                // 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29 など）は、取り決めどおり !INVALID（!PROTOCOL ではない）
                throw new Err("!INVALID", "[" + ComErrorCodes.NO_SUCH_DATE + "] 存在しない日付です: " + s);
            }
        }
        if (t.equals("bytes")) {
            if (s.length() % 2 != 0) {
                throw new ProtocolException("16 進ではありません");
            }
            byte[] b = new byte[s.length() / 2];
            for (int i = 0; i < b.length; i++) {
                b[i] = (byte) (hex(s.charAt(2 * i)) * 16 + hex(s.charAt(2 * i + 1)));
            }
            return b;
        }
        if (t.equals("table")) {
            return parseTable(s);
        }
        throw new ProtocolException("知らない型: " + t);
    }

    @SuppressWarnings("unchecked")
    static String format(String t, Object v) throws ProtocolException {
        if (v == null) {
            return NULL;
        }
        if (t.startsWith("list:")) {
            StringBuilder sb = new StringBuilder();
            boolean first = true;
            for (Object x : (List<Object>) v) {
                if (!first) {
                    sb.append('|');
                }
                first = false;
                sb.append(format(t.substring(5), x));
            }
            return sb.toString();
        }
        if (t.equals("int") || t.equals("long") || t.equals("enum")) {
            return String.valueOf(v);
        }
        if (t.equals("string")) {
            return escape((String) v);
        }
        if (t.equals("bool")) {
            return ((Boolean) v).booleanValue() ? "true" : "false";
        }
        if (t.equals("date")) {
            return v.toString();
        }
        if (t.equals("bytes")) {
            byte[] b = (byte[]) v;
            char[] h = "0123456789abcdef".toCharArray();
            StringBuilder sb = new StringBuilder(b.length * 2);
            for (byte x : b) {
                sb.append(h[(x >> 4) & 15]).append(h[x & 15]);
            }
            return sb.toString();
        }
        if (t.equals("table")) {
            return formatTable((List<List<String>>) v);
        }
        throw new ProtocolException("知らない型: " + t);
    }
}
