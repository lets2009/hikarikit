package com.mileagetechno.hikarikit.validate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.cell;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.fmtDec;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.foldKey;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.isDig;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec;
import com.mileagetechno.hikarikit.migrate.MigrateCore.IRow;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;

/** 表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id {@code validate.table.*}）。 */
public final class TableCheck {
    private TableCheck() {
    }

    private static List<String> row(String... cells) {
        return new ArrayList<String>(Arrays.asList(cells));
    }

    private static List<Integer> keyCols(List<String> cols) {
        if (cols.isEmpty() || cols.size() > 20) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_KEY_COLUMNS);
        }
        List<Integer> out = new ArrayList<Integer>();
        for (String c : cols) {
            if (!isDig(c) || c.length() > 4 || c.charAt(0) == '0' || Integer.parseInt(c) > MAX_COLS
                    || out.contains(Integer.valueOf(Integer.parseInt(c)))) {
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_KEY_COLUMNS);
            }
            out.add(Integer.valueOf(Integer.parseInt(c)));
        }
        return out;
    }

    /** 表を検査の定義で検査して、誤りの一覧（行|列|理由の番号|日本語|値）を返す。 */
    public static List<List<String>> check(List<List<String>> table, List<List<String>> rules, String options) {
        try {
            return implCheck(table, rules, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK, new Object[] {table, rules, options});
        }
    }

    private static List<List<String>> implCheck(List<List<String>> table, List<List<String>> rules, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim", "nulls", "all", "max_errors");
        boolean header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        boolean nulls = MigrateCore.optInt(o, "nulls", 0, 1, 0) == 1;
        boolean allf = MigrateCore.optInt(o, "all", 0, 1, 0) == 1;
        int maxe = MigrateCore.optInt(o, "max_errors", 1, 10000000, 1000000);
        Map<Integer, List<RuleCheck.Use>> cols = RuleCheck.prepRules(rules);
        MigrateCore.checkTable(table);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int ri = 1; ri <= table.size(); ri++) {
            if (header && ri == 1) {
                continue;
            }
            List<String> r = table.get(ri - 1);
            for (Map.Entry<Integer, List<RuleCheck.Use>> ce : cols.entrySet()) {
                int col = ce.getKey().intValue();
                String raw = cell(r, col);
                String v = trim ? strip(raw) : raw;
                boolean blank = nulls ? MigrateCore.isBlank(v) : strip(v).isEmpty();
                for (RuleCheck.Use u : ce.getValue()) {
                    int code = RuleCheck.reasonOfKind(u.kind);
                    boolean bad;
                    if (u.kind.equals("required")) {
                        bad = blank;
                    } else if (blank) {
                        continue;
                    } else {
                        bad = !RuleCheck.runRuleSafe(u.kind, v, u.params);
                    }
                    if (bad) {
                        out.add(row(String.valueOf(ri), String.valueOf(col), String.valueOf(code), RuleCheck.reasonOf(code), raw));
                        if (out.size() >= maxe) {
                            return out;
                        }
                        if (!allf) {
                            break;
                        }
                        if (u.kind.equals("required")) {
                            break;
                        }
                    }
                }
            }
        }
        return out;
    }

    /** 誤りの一覧を理由ごとに数える（番号|日本語|件数）。 */
    public static List<List<String>> summary(List<List<String>> errors) {
        try {
            return implSummary(errors);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_SUMMARY, new Object[] {errors});
        }
    }

    private static List<List<String>> implSummary(List<List<String>> errors) {
        for (List<String> r : errors) {
            if (r.size() != 5) {
                throw HikariKitError.shape("表の列の数が 5 ではありません");      // 誤りの一覧は 行|列|番号|理由|値 の 5 列
            }
        }
        Map<BigInteger, Integer> cnt = new TreeMap<BigInteger, Integer>();
        for (List<String> r : errors) {
            if (!isDig(r.get(2))) {
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_ERROR_LIST);
            }
            BigInteger k = new BigInteger(r.get(2));
            Integer v = cnt.get(k);
            cnt.put(k, Integer.valueOf(v == null ? 1 : v.intValue() + 1));
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<BigInteger, Integer> e : cnt.entrySet()) {
            String reason = e.getKey().bitLength() < 31 ? RuleCheck.reasonOf(e.getKey().intValue()) : "";
            out.add(row(e.getKey().toString(), reason, String.valueOf(e.getValue())));
        }
        return out;
    }

    private static List<String> keyOf(List<String> cs, int fold) {
        List<String> k = new ArrayList<String>();
        for (String x : cs) {
            k.add(foldKey(x, fold));
        }
        return k;
    }

    private static boolean allBlank(List<String> cs) {
        for (String x : cs) {
            if (!strip(x).isEmpty()) {
                return false;
            }
        }
        return true;
    }

    private static String join(String sep, List<String> l) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < l.size(); i++) {
            if (i > 0) {
                sb.append(sep);
            }
            sb.append(l.get(i));
        }
        return sb.toString();
    }

    private static String joinInts(String sep, List<Integer> l) {
        List<String> s = new ArrayList<String>();
        for (Integer i : l) {
            s.add(String.valueOf(i));
        }
        return join(sep, s);
    }

    /** キーの重複を見つける（行|先の行|キーの値…）。 */
    public static List<List<String>> findDuplicates(List<List<String>> table, List<String> keys, String options) {
        try {
            return implFindDuplicates(table, keys, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_FIND_DUPLICATES, new Object[] {table, keys, options});
        }
    }

    private static List<List<String>> implFindDuplicates(List<List<String>> table, List<String> keys, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "fold", "skip_blank");
        boolean header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        int fold = MigrateCore.optInt(o, "fold", 0, 7, 0);
        boolean skip = MigrateCore.optInt(o, "skip_blank", 0, 1, 0) == 1;
        List<Integer> kc = keyCols(keys);
        Map<List<String>, Integer> seen = new HashMap<List<String>, Integer>();
        List<List<String>> out = new ArrayList<List<String>>();
        for (IRow r : MigrateCore.dataRows(table, header)) {
            List<String> cs = new ArrayList<String>();
            for (Integer c : kc) {
                cs.add(cell(r.cells, c.intValue()));
            }
            if (skip && allBlank(cs)) {
                continue;
            }
            List<String> k = keyOf(cs, fold);
            Integer prev = seen.get(k);
            if (prev != null) {
                List<String> x = row(String.valueOf(r.idx), String.valueOf(prev));
                x.addAll(cs);
                out.add(x);
            } else {
                seen.put(k, Integer.valueOf(r.idx));
            }
        }
        return out;
    }

    /** コードが別の表にあるか調べる（参照の検査）。 */
    public static List<List<String>> checkRef(List<List<String>> table, List<String> cols, List<List<String>> ref,
            List<String> refcols, String options) {
        try {
            return implCheckRef(table, cols, ref, refcols, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_REF, new Object[] {table, cols, ref, refcols, options});
        }
    }

    private static List<List<String>> implCheckRef(List<List<String>> table, List<String> cols, List<List<String>> ref, List<String> refcols, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "ref_header", "fold", "skip_blank");
        boolean header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean rheader = MigrateCore.optInt(o, "ref_header", 0, 1, 0) == 1;
        int fold = MigrateCore.optInt(o, "fold", 0, 7, 0);
        boolean skip = MigrateCore.optInt(o, "skip_blank", 0, 1, 1) == 1;
        List<Integer> kc = keyCols(cols);
        List<Integer> rc = keyCols(refcols);
        if (kc.size() != rc.size()) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.KEY_COLUMN_COUNT_MISMATCH);
        }
        Set<List<String>> keys = new HashSet<List<String>>();
        for (IRow r : MigrateCore.dataRows(ref, rheader)) {
            List<String> cs = new ArrayList<String>();
            for (Integer c : rc) {
                cs.add(foldKey(cell(r.cells, c.intValue()), fold));
            }
            keys.add(cs);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        for (IRow r : MigrateCore.dataRows(table, header)) {
            List<String> cs = new ArrayList<String>();
            for (Integer c : kc) {
                cs.add(cell(r.cells, c.intValue()));
            }
            if (skip && allBlank(cs)) {
                continue;
            }
            if (!keys.contains(keyOf(cs, fold))) {
                out.add(row(String.valueOf(r.idx), joinInts("+", kc), "191", RuleCheck.reasonOf(191), join(",", cs)));
            }
        }
        return out;
    }

    // ---- 行の間の検査
    private static final List<String> ROW_KINDS = Arrays.asList("le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany");

    private static final class RowRule {
        final String kind;
        final List<Integer> cols;
        final String extra;

        RowRule(String kind, List<Integer> cols, String extra) {
            this.kind = kind;
            this.cols = cols;
            this.extra = extra;
        }
    }

    private static int col(String x, String w) {
        if (!isDig(x) || x.length() > 4 || x.charAt(0) == '0' || Integer.parseInt(x) > MAX_COLS) {
            throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
        }
        return Integer.parseInt(x);
    }

    private static List<Integer> cols(List<String> r, int from, String w) {
        List<Integer> out = new ArrayList<Integer>();
        for (int i = from; i < r.size(); i++) {
            out.add(Integer.valueOf(col(r.get(i), w)));
        }
        return out;
    }

    private static List<RowRule> prepRowRules(List<List<String>> rr) {
        if (rr.size() > 10000) {
            throw HikariKitError.range("範囲の外です", ValidateErrorCodes.TOO_MANY_RULES);
        }
        List<RowRule> out = new ArrayList<RowRule>();
        int i = 0;
        for (List<String> r : rr) {
            i++;
            String w = "rules:" + i;
            if (r.isEmpty() || !ROW_KINDS.contains(r.get(0))) {
                throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
            }
            String k = r.get(0);
            if (k.equals("le") || k.equals("lt") || k.equals("eq") || k.equals("ne")) {
                if ((r.size() != 3 && r.size() != 4) || (r.size() == 4 && !r.get(3).equals("n") && !r.get(3).equals("d")
                        && !r.get(3).equals("s"))) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
                }
                List<Integer> c = new ArrayList<Integer>();
                c.add(Integer.valueOf(col(r.get(1), w)));
                c.add(Integer.valueOf(col(r.get(2), w)));
                out.add(new RowRule(k, c, r.size() == 4 ? r.get(3) : "n"));
            } else if (k.equals("sumeq")) {
                if (r.size() < 3) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
                }
                out.add(new RowRule(k, cols(r, 1, w), null));
            } else if (k.equals("prodeq")) {
                if (r.size() != 4) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
                }
                out.add(new RowRule(k, cols(r, 1, w), null));
            } else if (k.equals("reqif")) {
                if (r.size() != 4) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
                }
                List<Integer> c = new ArrayList<Integer>();
                c.add(Integer.valueOf(col(r.get(1), w)));
                c.add(Integer.valueOf(col(r.get(3), w)));
                out.add(new RowRule(k, c, r.get(2)));
            } else {
                if (r.size() < 3) {
                    throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
                }
                out.add(new RowRule(k, cols(r, 1, w), null));
            }
        }
        return out;
    }

    /** 比べるための値。n は {@link Dec}・d と s は文字列。読めなければ null。 */
    private static Object readCmp(String v, String t) {
        if (t.equals("n")) {
            try {
                return MigrateCore.readNumber(v, 0);
            } catch (HikariKitError | HikariKitDateException e) {
                return null;
            }
        }
        if (t.equals("d")) {
            return RuleCheck.dateIso(v);
        }
        return v;
    }

    private static int cmpVals(Object a, Object b, String t) {
        if (t.equals("n")) {
            return MigrateCore.decCmp((Dec) a, (Dec) b);
        }
        return MigrateCore.cmp((String) a, (String) b);
    }

    /** 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。 */
    public static List<List<String>> checkRows(List<List<String>> table, List<List<String>> rr, String options) {
        try {
            return implCheckRows(table, rr, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_ROWS, new Object[] {table, rr, options});
        }
    }

    private static List<List<String>> implCheckRows(List<List<String>> table, List<List<String>> rr, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "trim");
        boolean header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        List<RowRule> rules = prepRowRules(rr);
        List<List<String>> out = new ArrayList<List<String>>();
        for (IRow r : MigrateCore.dataRows(table, header)) {
            for (RowRule ru : rules) {
                List<String> vals = new ArrayList<String>();
                for (Integer c : ru.cols) {
                    String v = cell(r.cells, c.intValue());
                    vals.add(trim ? strip(v) : v);
                }
                String k = ru.kind;
                int code = 0;
                if (k.equals("le") || k.equals("lt") || k.equals("eq") || k.equals("ne")) {
                    String a = vals.get(0);
                    String b = vals.get(1);
                    if (strip(a).isEmpty() || strip(b).isEmpty()) {
                        continue;
                    }
                    Object x = readCmp(a, ru.extra);
                    Object y = readCmp(b, ru.extra);
                    if (x == null || y == null) {
                        code = 185;
                    } else {
                        int c = cmpVals(x, y, ru.extra);
                        boolean bad = k.equals("le") ? c > 0 : k.equals("lt") ? c >= 0 : k.equals("eq") ? c != 0 : c == 0;
                        if (bad) {
                            code = k.equals("le") ? 181 : k.equals("lt") ? 182 : k.equals("eq") ? 183 : 184;
                        }
                    }
                } else if (k.equals("sumeq")) {
                    if (strip(vals.get(0)).isEmpty()) {
                        continue;
                    }
                    Dec tot;
                    List<Dec> parts = new ArrayList<Dec>();
                    try {
                        tot = MigrateCore.readNumber(vals.get(0), 0);
                        for (int i = 1; i < vals.size(); i++) {
                            if (!strip(vals.get(i)).isEmpty()) {
                                parts.add(MigrateCore.readNumber(vals.get(i), 0));
                            }
                        }
                    } catch (HikariKitError | HikariKitDateException e) {
                        out.add(errRow(r.idx, ru.cols, 185, vals));
                        continue;
                    }
                    parts.add(new Dec(BigInteger.ZERO, 0));
                    Dec s = MigrateCore.sumScaled(parts, false);
                    if (MigrateCore.decCmp(tot, s) != 0) {
                        code = 186;
                    }
                } else if (k.equals("prodeq")) {
                    boolean anyBlank = false;
                    for (String v : vals) {
                        if (strip(v).isEmpty()) {
                            anyBlank = true;
                        }
                    }
                    if (anyBlank) {
                        continue;
                    }
                    Dec tot;
                    Dec a;
                    Dec b;
                    try {
                        tot = MigrateCore.readNumber(vals.get(0), 0);
                        a = MigrateCore.readNumber(vals.get(1), 0);
                        b = MigrateCore.readNumber(vals.get(2), 0);
                    } catch (HikariKitError | HikariKitDateException e) {
                        out.add(errRow(r.idx, ru.cols, 185, vals));
                        continue;
                    }
                    if (MigrateCore.decCmp(tot.v, tot.s, a.v.multiply(b.v), a.s + b.s) != 0) {
                        code = 187;
                    }
                } else if (k.equals("reqif")) {
                    if (vals.get(0).equals(ru.extra) && strip(vals.get(1)).isEmpty()) {
                        code = 188;
                    }
                } else if (allBlank(vals)) {
                    code = 189;
                }
                if (code != 0) {
                    out.add(errRow(r.idx, ru.cols, code, vals));
                }
            }
        }
        return out;
    }

    private static List<String> errRow(int ri, List<Integer> cols, int code, List<String> vals) {
        return row(String.valueOf(ri), joinInts("+", cols), String.valueOf(code), RuleCheck.reasonOf(code), join(",", vals));
    }

    private static int specCol(Map<String, String> o, String name) {
        String v = o.get(name);
        if (!isDig(v) || v.length() > 4 || v.charAt(0) == '0' || Integer.parseInt(v) > MAX_COLS) {
            throw HikariKitError.invalid(name, "不正な値です", ValidateErrorCodes.BAD_SUM_COLUMN);
        }
        return Integer.parseInt(v);
    }

    /** 合計が明細の和と合うか調べる。 */
    public static List<List<String>> checkSum(List<List<String>> detail, List<List<String>> totals, String spec) {
        try {
            return implCheckSum(detail, totals, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_TABLE_CHECK_SUM, new Object[] {detail, totals, spec});
        }
    }

    private static List<List<String>> implCheckSum(List<List<String>> detail, List<List<String>> totals, String spec) {
        Map<String, String> o = MigrateCore.parseOptsReq(spec,
                new String[] {"key", "value", "tkey", "tvalue", "header", "total_header", "trim"}, "key", "value", "tkey", "tvalue");
        int kcol = specCol(o, "key");
        int vcol = specCol(o, "value");
        int tkcol = specCol(o, "tkey");
        int tvcol = specCol(o, "tvalue");
        boolean h = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        boolean th = MigrateCore.optInt(o, "total_header", 0, 1, 0) == 1;
        boolean trim = MigrateCore.optInt(o, "trim", 0, 1, 0) == 1;
        Map<String, List<Dec>> sums = new HashMap<String, List<Dec>>();
        List<Integer> badRows = new ArrayList<Integer>();
        List<IRow> drows = MigrateCore.dataRows(detail, h);
        for (IRow r : drows) {
            String k = keyOf(r.cells, kcol, trim);
            String v = cell(r.cells, vcol);
            List<Dec> l = sums.get(k);
            if (l == null) {
                l = new ArrayList<Dec>();
                sums.put(k, l);
            }
            if (strip(v).isEmpty()) {
                continue;
            }
            try {
                l.add(MigrateCore.readNumber(v, 0));
            } catch (HikariKitError | HikariKitDateException e) {
                badRows.add(Integer.valueOf(r.idx));
            }
        }
        List<List<String>> out203 = new ArrayList<List<String>>();
        for (Integer ri : badRows) {
            out203.add(row(String.valueOf(ri), String.valueOf(vcol), "203", RuleCheck.reasonOf(203), cell(detail.get(ri.intValue() - 1), vcol)));
        }
        Set<String> tkeys = new HashSet<String>();
        List<List<String>> e201 = new ArrayList<List<String>>();
        List<List<String>> t203 = new ArrayList<List<String>>();
        for (IRow r : MigrateCore.dataRows(totals, th)) {
            String k = keyOf(r.cells, tkcol, trim);
            tkeys.add(k);
            String tv = cell(r.cells, tvcol);
            if (strip(tv).isEmpty()) {
                continue;
            }
            Dec t;
            try {
                t = MigrateCore.readNumber(tv, 0);
            } catch (HikariKitError | HikariKitDateException e) {
                t203.add(row(String.valueOf(r.idx), String.valueOf(tvcol), "203", RuleCheck.reasonOf(203), tv));
                continue;
            }
            List<Dec> l = new ArrayList<Dec>();
            if (sums.containsKey(k)) {
                l.addAll(sums.get(k));
            }
            l.add(new Dec(BigInteger.ZERO, 0));
            Dec s = MigrateCore.sumScaled(l, false);
            if (MigrateCore.decCmp(t, s) != 0) {
                e201.add(row(String.valueOf(r.idx), String.valueOf(tvcol), "201", RuleCheck.reasonOf(201), tv + "/" + fmtDec(s.v, s.s)));
            }
        }
        List<List<String>> e202 = new ArrayList<List<String>>();
        for (IRow r : drows) {
            if (!tkeys.contains(keyOf(r.cells, kcol, trim))) {
                e202.add(row(String.valueOf(r.idx), String.valueOf(kcol), "202", RuleCheck.reasonOf(202), cell(r.cells, kcol)));
            }
        }
        List<List<String>> out = new ArrayList<List<String>>(e201);
        out.addAll(e202);
        out.addAll(out203);
        out.addAll(t203);
        return out;
    }

    private static String keyOf(List<String> r, int c, boolean trim) {
        String v = cell(r, c);
        return trim ? strip(v) : v;
    }
}
