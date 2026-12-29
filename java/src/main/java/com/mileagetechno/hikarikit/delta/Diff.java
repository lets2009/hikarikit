package com.mileagetechno.hikarikit.delta;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.cell;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** 前後の表の差分（追加・変更・削除）の抽出（関数 id {@code delta.diff.*}）。 */
public final class Diff {
    private Diff() {
    }

    private static final class Spec {
        List<Integer> key;
        List<Integer> cols;
        boolean header;
        int dupkey;
        boolean trim;
        List<Integer> num;
    }

    private static Spec deltaSpec(String spec) {
        Map<String, String> o = MigrateCore.parseOptsReq(spec, new String[] {"key", "cols", "header", "dupkey", "trim", "num"}, "key");
        Spec s = new Spec();
        s.key = MigrateCore.parseCols(o.get("key"), "key", 20);
        s.cols = MigrateCore.optCols(o, "cols", MAX_COLS);
        if (s.cols != null) {
            for (Integer c : s.cols) {
                if (s.key.contains(c)) {
                    throw HikariKitError.invalid("cols", "不正な値です", DeltaErrorCodes.COLS_OVERLAP_KEY);
                }
            }
        }
        List<Integer> n = MigrateCore.optCols(o, "num", MAX_COLS);
        s.num = n == null ? new ArrayList<Integer>() : n;
        s.header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        s.dupkey = MigrateCore.optInt(o, "dupkey", 0, 2, 0);
        s.trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        return s;
    }

    private static final class Item {
        final List<String> key;
        List<String> row;
        final int idx;

        Item(List<String> key, int idx, List<String> row) {
            this.key = key;
            this.idx = idx;
            this.row = row;
        }
    }

    /** キーの順に並べた行。同じキーは dupkey: 0 INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定。 */
    private static List<Item> loadKeyed(List<List<String>> table, Spec sp, String label) {
        MigrateCore.checkTable(table);
        List<Item> items = new ArrayList<Item>();
        for (int i = 1; i <= table.size(); i++) {
            if (sp.header && i == 1) {
                continue;
            }
            List<String> r = table.get(i - 1);
            List<String> k = new ArrayList<String>();
            for (Integer c : sp.key) {
                String v = cell(r, c.intValue());
                k.add(sp.trim ? strip(v) : v);
            }
            items.add(new Item(k, i, r));
        }
        Collections.sort(items, new Comparator<Item>() {      // 安定な並べ替え（同じキーは行の順）
            @Override
            public int compare(Item a, Item b) {
                return MigrateCore.cmpList(a.key, b.key);
            }
        });
        List<Item> out = new ArrayList<Item>();
        int minDup = -1;
        for (Item it : items) {
            if (!out.isEmpty() && out.get(out.size() - 1).key.equals(it.key)) {
                if (minDup < 0 || it.idx < minDup) {
                    minDup = it.idx;
                }
                if (sp.dupkey == 2) {
                    out.get(out.size() - 1).row = it.row;
                }
                continue;
            }
            out.add(new Item(it.key, it.idx, it.row));
        }
        if (minDup >= 0 && sp.dupkey == 0) {
            throw HikariKitError.invalid(label + ":" + minDup, "不正な値です", DeltaErrorCodes.DUPLICATE_KEY);       // 2 回目以降の行のうち、いちばん若い行
        }
        return out;
    }

    private static boolean cellsEqual(String a, String b, boolean trim, boolean numeric) {
        if (trim) {
            a = strip(a);
            b = strip(b);
        }
        if (numeric) {
            if (a.isEmpty() && b.isEmpty()) {
                return true;
            }
            try {
                return MigrateCore.decCmp(MigrateCore.readNumber(a, 0), MigrateCore.readNumber(b, 0)) == 0;
            } catch (IllegalArgumentException e) {
                return a.equals(b);
            }
        }
        return a.equals(b);
    }

    private static final class Event {
        final char kind;
        final List<String> ra;
        final List<String> rb;
        final List<Integer> ch;

        Event(char kind, List<String> ra, List<String> rb, List<Integer> ch) {
            this.kind = kind;
            this.ra = ra;
            this.rb = rb;
            this.ch = ch;
        }
    }

    private static final class Result {
        final List<Event> events = new ArrayList<Event>();
        List<Integer> key;
    }

    private static Result delta(List<List<String>> before, List<List<String>> after, String spec) {
        Spec sp = deltaSpec(spec);
        List<Item> a = loadKeyed(before, sp, "before");
        List<Item> b = loadKeyed(after, sp, "after");
        int w = Math.max(MigrateCore.width(before), MigrateCore.width(after));
        List<Integer> cmpCols = sp.cols;
        if (cmpCols == null) {
            cmpCols = new ArrayList<Integer>();
            for (int c = 1; c <= w; c++) {
                if (!sp.key.contains(Integer.valueOf(c))) {
                    cmpCols.add(Integer.valueOf(c));
                }
            }
        }
        Result res = new Result();
        res.key = sp.key;
        int i = 0;
        int j = 0;
        while (i < a.size() || j < b.size()) {
            int c = j >= b.size() ? -1 : i >= a.size() ? 1 : MigrateCore.cmpList(a.get(i).key, b.get(j).key);
            if (c < 0) {
                res.events.add(new Event('D', a.get(i).row, null, new ArrayList<Integer>()));
                i++;
            } else if (c > 0) {
                res.events.add(new Event('A', null, b.get(j).row, new ArrayList<Integer>()));
                j++;
            } else {
                List<String> ra = a.get(i).row;
                List<String> rb = b.get(j).row;
                List<Integer> ch = new ArrayList<Integer>();
                for (Integer cc : cmpCols) {
                    if (!cellsEqual(cell(ra, cc.intValue()), cell(rb, cc.intValue()), sp.trim, sp.num.contains(cc))) {
                        ch.add(cc);
                    }
                }
                res.events.add(new Event(ch.isEmpty() ? 'U' : 'C', ra, rb, ch));
                i++;
                j++;
            }
        }
        return res;
    }

    private static List<String> row(String... cells) {
        return new ArrayList<String>(Arrays.asList(cells));
    }

    /** 前後の表の差分（種別|列|前|後|キー…。追加 A・削除 D・変更 C は変わった列ごと）。 */
    public static List<List<String>> diff(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implDiff(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_DIFF, new Object[] {before, after, spec});
        }
    }

    private static List<List<String>> implDiff(List<List<String>> before, List<List<String>> after, String spec) {
        Result r = delta(before, after, spec);
        List<List<String>> out = new ArrayList<List<String>>();
        for (Event e : r.events) {
            List<String> keycells = new ArrayList<String>();
            List<String> src = e.rb != null ? e.rb : e.ra;
            for (Integer c : r.key) {
                keycells.add(cell(src, c.intValue()));
            }
            if (e.kind == 'A' || e.kind == 'D') {
                List<String> x = row(String.valueOf(e.kind), "0", "", "");
                x.addAll(keycells);
                out.add(x);
            } else if (e.kind == 'C') {
                for (Integer c : e.ch) {
                    List<String> x = row("C", String.valueOf(c), cell(e.ra, c.intValue()), cell(e.rb, c.intValue()));
                    x.addAll(keycells);
                    out.add(x);
                }
            }
        }
        return out;
    }

    private static List<List<String>> rowsOf(Result r, char kind, boolean after) {
        List<List<String>> out = new ArrayList<List<String>>();
        for (Event e : r.events) {
            if (e.kind == kind) {
                out.add(new ArrayList<String>(after ? e.rb : e.ra));
            }
        }
        return out;
    }

    /** 追加された行。 */
    public static List<List<String>> added(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implAdded(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_ADDED, new Object[] {before, after, spec});
        }
    }

    private static List<List<String>> implAdded(List<List<String>> before, List<List<String>> after, String spec) {
        return rowsOf(delta(before, after, spec), 'A', true);
    }

    /** 削除された行。 */
    public static List<List<String>> deleted(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implDeleted(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_DELETED, new Object[] {before, after, spec});
        }
    }

    private static List<List<String>> implDeleted(List<List<String>> before, List<List<String>> after, String spec) {
        return rowsOf(delta(before, after, spec), 'D', false);
    }

    /** 変更された行（後の姿）。 */
    public static List<List<String>> changedRows(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implChangedRows(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_CHANGED_ROWS, new Object[] {before, after, spec});
        }
    }

    private static List<List<String>> implChangedRows(List<List<String>> before, List<List<String>> after, String spec) {
        return rowsOf(delta(before, after, spec), 'C', true);
    }

    /** 追加・変更・削除・変更なしの件数。 */
    public static List<Object> summary(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implSummary(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_SUMMARY, new Object[] {before, after, spec});
        }
    }

    private static List<Object> implSummary(List<List<String>> before, List<List<String>> after, String spec) {
        int[] n = new int[4];
        for (Event e : delta(before, after, spec).events) {
            n[e.kind == 'A' ? 0 : e.kind == 'C' ? 1 : e.kind == 'D' ? 2 : 3]++;
        }
        List<Object> out = new ArrayList<Object>();
        for (int x : n) {
            out.add(Integer.valueOf(x));
        }
        return out;
    }

    /** 列ごとの変更の件数（列|件数）。 */
    public static List<List<String>> changedColumns(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implChangedColumns(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_CHANGED_COLUMNS, new Object[] {before, after, spec});
        }
    }

    private static List<List<String>> implChangedColumns(List<List<String>> before, List<List<String>> after, String spec) {
        Map<Integer, Integer> cnt = new TreeMap<Integer, Integer>();
        for (Event e : delta(before, after, spec).events) {
            for (Integer c : e.ch) {
                Integer v = cnt.get(c);
                cnt.put(c, Integer.valueOf(v == null ? 1 : v.intValue() + 1));
            }
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<Integer, Integer> e : cnt.entrySet()) {
            out.add(row(String.valueOf(e.getKey()), String.valueOf(e.getValue())));
        }
        return out;
    }

    /** 前後で差分が無いか。 */
    public static boolean isSame(List<List<String>> before, List<List<String>> after, String spec) {
        try {
            return implIsSame(before, after, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DeltaErrorCodes.LOOK_DIFF_IS_SAME, new Object[] {before, after, spec});
        }
    }

    private static boolean implIsSame(List<List<String>> before, List<List<String>> after, String spec) {
        for (Event e : delta(before, after, spec).events) {
            if (e.kind != 'U') {
                return false;
            }
        }
        return true;
    }
}
