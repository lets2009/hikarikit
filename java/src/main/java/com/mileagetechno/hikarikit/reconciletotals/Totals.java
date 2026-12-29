package com.mileagetechno.hikarikit.reconciletotals;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.cell;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.fmtDec;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.isDig;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.UnreachableGenerated;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec;
import com.mileagetechno.hikarikit.migrate.MigrateCore.IRow;
import com.mileagetechno.hikarikit.migrate.MigrateErrorCodes;
import java.io.ByteArrayOutputStream;
import java.math.BigInteger;
import java.nio.charset.Charset;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;

/** 移行の前後の照合: ハッシュ・合計・コントロールトータル・突き合わせ（関数 id {@code reconcile_totals.total.*}）。 */
public final class Totals {
    private Totals() {
    }

    private static final Charset UTF8 = Charset.forName("UTF-8");
    private static final BigInteger MASK128 = BigInteger.ONE.shiftLeft(128).subtract(BigInteger.ONE);

    /** SHA-256 は Java の標準の部品に必ずあるので、getInstance の検査例外の握り（到達しない）だけのために測定から外す。 */
    @UnreachableGenerated
    private static byte[] sha256(byte[] b) {
        try {
            return MessageDigest.getInstance("SHA-256").digest(b);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    private static String hex(byte[] b, int n) {
        char[] h = "0123456789abcdef".toCharArray();
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < n; i++) {
            sb.append(h[(b[i] >> 4) & 15]).append(h[b[i] & 15]);
        }
        return sb.toString();
    }

    private static void enc(ByteArrayOutputStream out, String c) {
        byte[] b = c.getBytes(UTF8);
        byte[] n = String.valueOf(b.length).getBytes(UTF8);
        out.write(n, 0, n.length);
        out.write(':');
        out.write(b, 0, b.length);
    }

    /** 列のセル 1 つのダイジェスト（32 バイト）。 */
    private static byte[] cellDigest(String c) {
        ByteArrayOutputStream o = new ByteArrayOutputStream();
        o.write('C');
        enc(o, c);
        return sha256(o.toByteArray());
    }

    private static byte[] rowDigest(List<String> cells) {
        ByteArrayOutputStream o = new ByteArrayOutputStream();
        o.write('R');
        byte[] n = String.valueOf(cells.size()).getBytes(UTF8);
        o.write(n, 0, n.length);
        o.write(';');
        for (String c : cells) {
            enc(o, c);
        }
        return sha256(o.toByteArray());
    }

    /** 順序によらないハッシュ: 各ダイジェストの先頭 16 バイトを 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする。 */
    private static String setHash(List<byte[]> digests) {
        BigInteger t = BigInteger.ZERO;
        for (byte[] d : digests) {
            byte[] h = Arrays.copyOf(d, 16);
            t = t.add(new BigInteger(1, h)).and(MASK128);
        }
        String s = t.toString(16);
        StringBuilder sb = new StringBuilder();
        for (int i = s.length(); i < 32; i++) {
            sb.append('0');
        }
        return sb.append(s).toString();
    }

    /** 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする。 */
    private static String orderedHash(List<byte[]> digests) {
        ByteArrayOutputStream o = new ByteArrayOutputStream();
        for (byte[] d : digests) {
            o.write(d, 0, d.length);
        }
        return hex(sha256(o.toByteArray()), 16);
    }

    private static String normCell(String c, boolean trim, boolean num) {
        if (trim) {
            c = strip(c);
        }
        if (num) {
            if (strip(c).isEmpty()) {
                return "";
            }
            Dec d = MigrateCore.readNumber(c, 2);
            return fmtDec(d.v, d.s);
        }
        return c;
    }

    private static List<String> colnorm(List<IRow> rows, int col, boolean trim, boolean num) {
        List<String> out = new ArrayList<String>();
        for (IRow r : rows) {
            try {
                out.add(normCell(cell(r.cells, col), trim, num));
            } catch (IllegalArgumentException e) {
                throw MigrateCore.at(e, String.valueOf(r.idx));
            }
        }
        return out;
    }

    private static final class RowOpts {
        boolean header;
        boolean trim;
        List<Integer> num;
        List<Integer> cols;
    }

    private static RowOpts rowOpts(String options, String... allowed) {
        Map<String, String> o = MigrateCore.parseOpts(options, allowed);
        RowOpts r = new RowOpts();
        r.header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        r.trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        List<Integer> n = MigrateCore.optCols(o, "num", MAX_COLS);
        r.num = n == null ? new ArrayList<Integer>() : n;
        r.cols = MigrateCore.optCols(o, "cols", MAX_COLS);
        return r;
    }

    private static RowOpts rowOpts(String options) {
        return rowOpts(options, "header", "trim", "num", "cols");
    }

    /** 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。 */
    private static List<String> rowCells(List<String> row, List<Integer> cols, int ncolsAll, boolean trim, List<Integer> num, int ri) {
        List<Integer> cs = cols;
        if (cs == null) {
            cs = new ArrayList<Integer>();
            for (int c = 1; c <= ncolsAll; c++) {
                cs.add(Integer.valueOf(c));
            }
        }
        List<String> out = new ArrayList<String>();
        int p = 0;
        for (Integer c : cs) {
            p++;
            try {
                out.add(normCell(cell(row, c.intValue()), trim, num.contains(Integer.valueOf(p))));
            } catch (IllegalArgumentException e) {
                throw MigrateCore.at(e, ri + ":" + c);
            }
        }
        return out;
    }

    private static List<byte[]> digests(List<List<String>> table, boolean h, boolean t, List<Integer> num, List<Integer> cols) {
        List<IRow> rows = MigrateCore.dataRows(table, h);
        int w = MigrateCore.width(table);
        List<byte[]> out = new ArrayList<byte[]>();
        for (IRow r : rows) {
            out.add(rowDigest(rowCells(r.cells, cols, w, t, num, r.idx)));
        }
        return out;
    }

    private static List<Dec> readColNums(List<IRow> rows, int col, int blankMode) {
        List<Dec> vals = new ArrayList<Dec>();
        for (IRow r : rows) {
            String c = cell(r.cells, col);
            if (strip(c).isEmpty()) {
                if (blankMode == 1) {
                    throw HikariKitError.invalid(String.valueOf(r.idx), "不正な値です", ReconcileTotalsErrorCodes.BLANK_NUMBER);
                }
                continue;
            }
            try {
                vals.add(MigrateCore.readNumber(c, 0));
            } catch (IllegalArgumentException e) {
                throw MigrateCore.at(e, String.valueOf(r.idx));
            }
        }
        return vals;
    }

    private static final List<String> CT_KINDS = Arrays.asList("sum", "hash", "ordhash", "nonblank", "blank", "distinct");

    /** SHA-256 を 16 進で出す（UTF-8）。 */
    public static String sha256Hex(String t) {
        MigrateCore.surrogateFree(t);
        return hex(sha256(t.getBytes(UTF8)), 32);
    }

    private static List<byte[]> cellDigests(List<String> vals) {
        List<byte[]> out = new ArrayList<byte[]>();
        for (String v : vals) {
            out.add(cellDigest(v));
        }
        return out;
    }

    /** 列のハッシュ（行の順によらない）。 */
    public static String columnHash(List<List<String>> table, int col, String options) {
        try {
            return implColumnHash(table, col, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH, new Object[] {table, col, options});
        }
    }

    private static String implColumnHash(List<List<String>> table, int col, String options) {
        MigrateCore.needCol(col);
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim", "num");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        boolean n = MigrateCore.optInt(o, "num", 0, 1, 0) == 1;
        return setHash(cellDigests(colnorm(MigrateCore.dataRows(table, h), col, t, n)));
    }

    /** 列のハッシュ（行の順を含む）。 */
    public static String columnHashOrdered(List<List<String>> table, int col, String options) {
        try {
            return implColumnHashOrdered(table, col, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_HASH_ORDERED, new Object[] {table, col, options});
        }
    }

    private static String implColumnHashOrdered(List<List<String>> table, int col, String options) {
        MigrateCore.needCol(col);
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim", "num");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        boolean n = MigrateCore.optInt(o, "num", 0, 1, 0) == 1;
        return orderedHash(cellDigests(colnorm(MigrateCore.dataRows(table, h), col, t, n)));
    }

    /** 1 行のハッシュ。 */
    public static String rowHash(List<String> cells, String options) {
        try {
            return implRowHash(cells, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_ROW_HASH, new Object[] {cells, options});
        }
    }

    private static String implRowHash(List<String> cells, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "trim", "num");
        boolean t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        List<Integer> n = MigrateCore.optCols(o, "num", MAX_COLS);
        List<Integer> num = n == null ? new ArrayList<Integer>() : n;
        if (cells.size() > MAX_COLS) {
            throw HikariKitError.range("範囲の外です", ReconcileTotalsErrorCodes.ROW_TOO_WIDE);
        }
        return hex(rowDigest(rowCells(cells, null, cells.size(), t, num, 1)), 16);
    }

    /** 表のハッシュ（行の順によらない）。 */
    public static String tableHash(List<List<String>> table, String options) {
        try {
            return implTableHash(table, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH, new Object[] {table, options});
        }
    }

    private static String implTableHash(List<List<String>> table, String options) {
        RowOpts o = rowOpts(options);
        return setHash(digests(table, o.header, o.trim, o.num, o.cols));
    }

    /** 表のハッシュ（行の順を含む）。 */
    public static String tableHashOrdered(List<List<String>> table, String options) {
        try {
            return implTableHashOrdered(table, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_TABLE_HASH_ORDERED, new Object[] {table, options});
        }
    }

    private static String implTableHashOrdered(List<List<String>> table, String options) {
        RowOpts o = rowOpts(options);
        return orderedHash(digests(table, o.header, o.trim, o.num, o.cols));
    }

    /** 列の合計（小数も正確に）。 */
    public static String columnSum(List<List<String>> table, int col, String options) {
        try {
            return implColumnSum(table, col, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COLUMN_SUM, new Object[] {table, col, options});
        }
    }

    private static String implColumnSum(List<List<String>> table, int col, String options) {
        MigrateCore.needCol(col);
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "blank");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        int b = MigrateCore.optInt(o, "blank", 0, 1, 0);
        Dec t = MigrateCore.sumScaled(readColNums(MigrateCore.dataRows(table, h), col, b), true);
        return fmtDec(t.v, t.s);
    }

    private static final class Group {
        int n;
        final List<Dec> vs = new ArrayList<Dec>();
    }

    /** キーごとの件数と合計（キー|件数|合計）。 */
    public static List<List<String>> groupTotals(List<List<String>> table, int kcol, int vcol, String options) {
        try {
            return implGroupTotals(table, kcol, vcol, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_GROUP_TOTALS, new Object[] {table, kcol, vcol, options});
        }
    }

    private static List<List<String>> implGroupTotals(List<List<String>> table, int kcol, int vcol, String options) {
        MigrateCore.needCol(kcol);
        MigrateCore.needCol(vcol);
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean tr = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        List<IRow> rows = MigrateCore.dataRows(table, h);
        Map<String, Group> groups = new TreeMap<String, Group>(MigrateCore.CP_ORDER);
        int sc = 0;
        for (IRow r : rows) {
            String k = cell(r.cells, kcol);
            if (tr) {
                k = strip(k);
            }
            Group g = groups.get(k);
            if (g == null) {
                g = new Group();
                groups.put(k, g);
            }
            g.n++;
            String c = cell(r.cells, vcol);
            if (!strip(c).isEmpty()) {
                Dec v;
                try {
                    v = MigrateCore.readNumber(c, 0);
                } catch (IllegalArgumentException e) {
                    throw MigrateCore.at(e, String.valueOf(r.idx));
                }
                g.vs.add(v);
                if (v.s > sc) {
                    sc = v.s;
                }
            }
        }
        if (sc > MigrateCore.MAX_SCALE_SUM) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SCALE_TOO_LARGE);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<String, Group> e : groups.entrySet()) {
            List<Dec> vs = new ArrayList<Dec>(e.getValue().vs);
            vs.add(new Dec(BigInteger.ZERO, sc));
            Dec tot = MigrateCore.sumScaled(vs, true);
            out.add(new ArrayList<String>(Arrays.asList(e.getKey(), String.valueOf(e.getValue().n), fmtDec(tot.v, sc))));
        }
        return out;
    }

    /** コントロールトータル（件数・合計・ハッシュ）を出す（列|種類|値）。 */
    public static List<List<String>> controlTotals(List<List<String>> table, String spec, String options) {
        try {
            return implControlTotals(table, spec, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_CONTROL_TOTALS, new Object[] {table, spec, options});
        }
    }

    private static List<List<String>> implControlTotals(List<List<String>> table, String spec, String options) {
        // spec
        Map<String, String> so = MigrateCore.parseOpts(spec, "cols", "table");
        List<Integer> icol = new ArrayList<Integer>();
        List<String> ikind = new ArrayList<String>();
        if (so.containsKey("cols")) {
            List<String> parts = MigrateCore.splitStr(so.get("cols"), ",");
            if (parts.size() > MAX_COLS) {
                throw HikariKitError.invalid("cols", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC);
            }
            for (String p : parts) {
                int cp = p.indexOf(':');
                String c = cp < 0 ? p : p.substring(0, cp);
                String k = cp < 0 ? "" : p.substring(cp + 1);
                if (!isDig(c) || c.length() > 4 || c.charAt(0) == '0' || Integer.parseInt(c) > MAX_COLS || !CT_KINDS.contains(k)) {
                    throw HikariKitError.invalid("cols", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC);
                }
                icol.add(Integer.valueOf(Integer.parseInt(c)));
                ikind.add(k);
            }
        }
        String tk = so.get("table");
        if (tk != null && !tk.equals("hash") && !tk.equals("ordhash")) {
            throw HikariKitError.invalid("table", "不正な値です", ReconcileTotalsErrorCodes.BAD_CONTROL_SPEC);
        }
        RowOpts o = rowOpts(options, "header", "trim", "num");
        List<IRow> rows = MigrateCore.dataRows(table, o.header);
        List<List<String>> out = new ArrayList<List<String>>();
        out.add(new ArrayList<String>(Arrays.asList("0", "rows", String.valueOf(rows.size()))));
        for (int i = 0; i < icol.size(); i++) {
            int col = icol.get(i).intValue();
            String k = ikind.get(i);
            if (k.equals("sum")) {
                Dec ts = MigrateCore.sumScaled(readColNums(rows, col, 0), true);
                out.add(new ArrayList<String>(Arrays.asList(String.valueOf(col), k, fmtDec(ts.v, ts.s))));
                continue;
            }
            List<String> vals = colnorm(rows, col, o.trim, o.num.contains(Integer.valueOf(col)));
            String v;
            if (k.equals("hash")) {
                v = setHash(cellDigests(vals));
            } else if (k.equals("ordhash")) {
                v = orderedHash(cellDigests(vals));
            } else if (k.equals("nonblank")) {
                int n = 0;
                for (String x : vals) {
                    if (!strip(x).isEmpty()) {
                        n++;
                    }
                }
                v = String.valueOf(n);
            } else if (k.equals("blank")) {
                int n = 0;
                for (String x : vals) {
                    if (strip(x).isEmpty()) {
                        n++;
                    }
                }
                v = String.valueOf(n);
            } else {
                Set<String> s = new HashSet<String>();
                for (String x : vals) {
                    if (!strip(x).isEmpty()) {
                        s.add(x);
                    }
                }
                v = String.valueOf(s.size());
            }
            out.add(new ArrayList<String>(Arrays.asList(String.valueOf(col), k, v)));
        }
        if (tk != null) {
            List<byte[]> ds = digests(table, o.header, o.trim, o.num, null);
            out.add(new ArrayList<String>(Arrays.asList("0", "table" + tk, tk.equals("hash") ? setHash(ds) : orderedHash(ds))));
        }
        return out;
    }

    private static final class TKey implements Comparable<TKey> {
        final BigInteger n;
        final String kind;

        TKey(BigInteger n, String kind) {
            this.n = n;
            this.kind = kind;
        }

        @Override
        public int compareTo(TKey o) {
            int c = n.compareTo(o.n);
            return c != 0 ? c : MigrateCore.cmp(kind, o.kind);
        }
    }

    /** 移行の前後のコントロールトータルを突き合わせる（列|種類|前|後|結果）。 */
    public static List<List<String>> compareTotals(List<List<String>> a, List<List<String>> b) {
        try {
            return implCompareTotals(a, b);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_COMPARE_TOTALS, new Object[] {a, b});
        }
    }

    private static List<List<String>> implCompareTotals(List<List<String>> a, List<List<String>> b) {
        List<List<String>> all = new ArrayList<List<String>>(a);
        all.addAll(b);
        for (List<String> r : all) {
            if (r.size() != 3) {
                throw HikariKitError.shape("表の列の数が 3 ではありません");     // 表の列の数が決まった形（列|種類|値）と違う
            }
        }
        for (List<String> r : all) {
            if (!isDig(r.get(0))) {
                throw HikariKitError.invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BAD_TOTAL_COLUMN);
            }
        }
        Map<TKey, String> da = new TreeMap<TKey, String>();
        Map<TKey, String> db = new TreeMap<TKey, String>();
        for (List<String> r : a) {
            da.put(new TKey(new BigInteger(r.get(0)), r.get(1)), r.get(2));
        }
        for (List<String> r : b) {
            db.put(new TKey(new BigInteger(r.get(0)), r.get(1)), r.get(2));
        }
        TreeSet<TKey> keys = new TreeSet<TKey>(da.keySet());
        keys.addAll(db.keySet());
        List<List<String>> out = new ArrayList<List<String>>();
        for (TKey k : keys) {
            boolean ia = da.containsKey(k);
            boolean ib = db.containsKey(k);
            String col = k.n.toString();
            if (ia && ib) {
                String x = da.get(k);
                String y = db.get(k);
                boolean same = x.equals(y);
                if (!same && k.kind.equals("sum")) {
                    try {
                        same = MigrateCore.decCmp(MigrateCore.readNumber(x, 0), MigrateCore.readNumber(y, 0)) == 0;
                    } catch (IllegalArgumentException e) {
                        same = false;
                    }
                }
                out.add(new ArrayList<String>(Arrays.asList(col, k.kind, x, y, same ? "OK" : "NG")));
            } else if (ia) {
                out.add(new ArrayList<String>(Arrays.asList(col, k.kind, da.get(k), "", "前のみ")));
            } else {
                out.add(new ArrayList<String>(Arrays.asList(col, k.kind, "", db.get(k), "後のみ")));
            }
        }
        return out;
    }

    private static final class RH {
        final int row;
        final String hx;

        RH(int row, String hx) {
            this.row = row;
            this.hx = hx;
        }
    }

    private static List<RH> digs(List<List<String>> table, List<Integer> cols, boolean h, boolean t, List<Integer> num) {
        int w = MigrateCore.width(table);
        List<RH> out = new ArrayList<RH>();
        for (IRow r : MigrateCore.dataRows(table, h)) {
            out.add(new RH(r.idx, hex(rowDigest(rowCells(r.cells, cols, w, t, num, r.idx)), 16)));
        }
        return out;
    }

    private static final Comparator<RH> BY_HASH = new Comparator<RH>() {
        @Override
        public int compare(RH x, RH y) {
            int c = x.hx.compareTo(y.hx);
            return c != 0 ? c : Integer.compare(x.row, y.row);
        }
    };

    private static final Comparator<RH> BY_ROW = new Comparator<RH>() {
        @Override
        public int compare(RH x, RH y) {
            return Integer.compare(x.row, y.row); // 行番号は表の中で一意
        }
    };

    /** 移行の前後で、相手のない行を特定する（前/後|行|ハッシュ）。 */
    public static List<List<String>> unmatchedRows(List<List<String>> before, List<List<String>> after, String options) {
        try {
            return implUnmatchedRows(before, after, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_UNMATCHED_ROWS, new Object[] {before, after, options});
        }
    }

    private static List<List<String>> implUnmatchedRows(List<List<String>> before, List<List<String>> after, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim", "num", "cols", "cols_b");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean t = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        List<Integer> n = MigrateCore.optCols(o, "num", MAX_COLS);
        List<Integer> num = n == null ? new ArrayList<Integer>() : n;
        List<Integer> ca = MigrateCore.optCols(o, "cols", MAX_COLS);
        List<Integer> cb = MigrateCore.optCols(o, "cols_b", MAX_COLS);
        if (cb == null) {
            cb = ca;
        }
        List<RH> da = digs(before, ca, h, t, num);
        List<RH> db = digs(after, cb, h, t, num);
        List<RH> sa = new ArrayList<RH>(da);
        List<RH> sb = new ArrayList<RH>(db);
        Collections.sort(sa, BY_HASH);
        Collections.sort(sb, BY_HASH);
        int i = 0;
        int j = 0;
        List<RH> ua = new ArrayList<RH>();
        List<RH> ub = new ArrayList<RH>();
        while (i < sa.size() && j < sb.size()) {
            int c = sa.get(i).hx.compareTo(sb.get(j).hx);
            if (c == 0) {
                i++;
                j++;
            } else if (c < 0) {
                ua.add(sa.get(i));
                i++;
            } else {
                ub.add(sb.get(j));
                j++;
            }
        }
        ua.addAll(sa.subList(i, sa.size()));
        ub.addAll(sb.subList(j, sb.size()));
        Collections.sort(ua, BY_ROW);
        Collections.sort(ub, BY_ROW);
        List<List<String>> out = new ArrayList<List<String>>();
        for (RH r : ua) {
            out.add(new ArrayList<String>(Arrays.asList("前", String.valueOf(r.row), r.hx)));
        }
        for (RH r : ub) {
            out.add(new ArrayList<String>(Arrays.asList("後", String.valueOf(r.row), r.hx)));
        }
        return out;
    }

    /** 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る。先頭行|末尾行|ハッシュ）。 */
    public static List<List<String>> blockHashes(List<List<String>> table, int size, String options) {
        try {
            return implBlockHashes(table, size, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReconcileTotalsErrorCodes.LOOK_TOTAL_BLOCK_HASHES, new Object[] {table, size, options});
        }
    }

    private static List<List<String>> implBlockHashes(List<List<String>> table, int size, String options) {
        if (size < 1) {
            throw HikariKitError.invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BAD_BLOCK_SIZE);
        }
        if (size > MAX_LEN * 10) {
            throw HikariKitError.range("範囲の外です", ReconcileTotalsErrorCodes.BLOCK_SIZE_TOO_LARGE);
        }
        RowOpts o = rowOpts(options);
        List<IRow> rows = MigrateCore.dataRows(table, o.header);
        int w = MigrateCore.width(table);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int s = 0; s < rows.size(); s += size) {
            int e = (int) Math.min((long) rows.size(), (long) s + size);
            List<byte[]> ds = new ArrayList<byte[]>();
            for (int k = s; k < e; k++) {
                IRow r = rows.get(k);
                ds.add(rowDigest(rowCells(r.cells, o.cols, w, o.trim, o.num, r.idx)));
            }
            out.add(new ArrayList<String>(Arrays.asList(String.valueOf(rows.get(s).idx), String.valueOf(rows.get(e - 1).idx),
                    orderedHash(ds))));
        }
        return out;
    }
}
