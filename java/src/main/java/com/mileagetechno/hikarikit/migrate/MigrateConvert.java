package com.mileagetechno.hikarikit.migrate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.cell;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.isDig;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.date.Wareki;
import com.mileagetechno.hikarikit.datestext.DateText;
import com.mileagetechno.hikarikit.nayose.Nayose;
import com.mileagetechno.hikarikit.number.CheckDigits;
import com.mileagetechno.hikarikit.number.PhoneNumbers;
import com.mileagetechno.hikarikit.text.Cp932;
import com.mileagetechno.hikarikit.text.Kana;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/**
 * 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（関数 id {@code migrate.convert.*}）。
 * 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
 */
public final class MigrateConvert {
    private MigrateConvert() {
    }

    // ---- 引数の仕様: I 整数・S 文字列（空を許す）・SN 文字列（空は不可）・E 候補から選ぶ
    private static final class ArgSpec {
        final char type;       // 'I' 整数・'S' 文字列（空可）・'N' 文字列（空不可）・'E' 候補
        final long lo;
        final long hi;
        final long idef;
        final boolean hasIdef;
        final String sdef;     // null は必須
        final List<String> cands;

        ArgSpec(char type, long lo, long hi, long idef, boolean hasIdef, String sdef, List<String> cands) {
            this.type = type;
            this.lo = lo;
            this.hi = hi;
            this.idef = idef;
            this.hasIdef = hasIdef;
            this.sdef = sdef;
            this.cands = cands;
        }
    }

    private static ArgSpec ia(long lo, long hi) {
        return new ArgSpec('I', lo, hi, 0, false, null, null);
    }

    private static ArgSpec ia(long lo, long hi, long d) {
        return new ArgSpec('I', lo, hi, d, true, null, null);
    }

    private static ArgSpec sa(String d) {
        return new ArgSpec('S', 0, 0, 0, false, d, null);
    }

    private static ArgSpec na(String d) {
        return new ArgSpec('N', 0, 0, 0, false, d, null);
    }

    private static ArgSpec ea(String d, String... c) {
        return new ArgSpec('E', 0, 0, 0, false, d, Arrays.asList(c));
    }

    /** 変換の関数。p は {@link #normParams} の結果（整数は Integer・ほかは String）。 */
    private interface KFn {
        String apply(String t, Object[] p);
    }

    private static final class Kind {
        final ArgSpec[] spec;
        final boolean readsNumber;     // 値が空のゆれなら空にする（読み取りの種類か）
        final KFn fn;                  // null は apply だけ（concat）

        Kind(ArgSpec[] spec, boolean readsNumber, KFn fn) {
            this.spec = spec;
            this.readsNumber = readsNumber;
            this.fn = fn;
        }
    }

    private static final Map<String, Kind> KINDS = new TreeMap<String, Kind>();

    private static void kind(String name, boolean rn, KFn fn, ArgSpec... spec) {
        KINDS.put(name, new Kind(spec, rn, fn));
    }

    private static int pi(Object[] p, int k) {
        return ((Integer) p[k]).intValue();
    }

    private static String ps(Object[] p, int k) {
        return (String) p[k];
    }

    private static LocalDate parseDate(String t) {
        return DateText.parseDate(strip(t));
    }

    static {
        kind("copy", false, (t, p) -> t);
        kind("trim", false, (t, p) -> strip(t));
        kind("const", false, (t, p) -> ps(p, 0), sa(null));
        kind("default", false, (t, p) -> MigrateCore.isBlank(t) ? ps(p, 0) : t, sa(null));
        kind("blank", false, (t, p) -> MigrateCore.isBlank(t) ? "" : t);
        kind("upper", false, (t, p) -> MigrateCore.asciiUpper(t));
        kind("lower", false, (t, p) -> MigrateCore.asciiLower(t));
        kind("substr", false, (t, p) -> MigrateValue.substr(t, pi(p, 0), pi(p, 1)), ia(1, MAX_LEN), ia(0, MAX_LEN));
        kind("split", false, (t, p) -> MigrateValue.splitPart(t, ps(p, 0), pi(p, 1)), na(null), ia(1, MAX_LEN));
        kind("pad", false, (t, p) -> MigrateValue.pad(t, pi(p, 0), ps(p, 1), ps(p, 2).equals("L") ? 0 : 1),
                ia(0, MAX_LEN), sa("0"), ea("L", "L", "R"));
        kind("replace", false, (t, p) -> t.replace(ps(p, 0), ps(p, 1)), na(null), sa(null));
        kind("digits", false, (t, p) -> {
            String f = MigrateCore.foldWidth(t);
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < f.length(); i++) {
                char c = f.charAt(i);
                if (c >= '0' && c <= '9') {
                    sb.append(c);
                }
            }
            return sb.toString();
        });
        kind("fit", false, (t, p) -> MigrateValue.fitText(t, pi(p, 0), Arrays.asList("chars", "cp932", "utf8").indexOf(ps(p, 1)),
                Arrays.asList("cut", "error").indexOf(ps(p, 2))),
                ia(1, MAX_LEN), ea("chars", "chars", "cp932", "utf8"), ea("cut", "cut", "error"));
        kind("bool", true, (t, p) -> MigrateCore.parseBool(t).booleanValue() ? ps(p, 0) : ps(p, 1), sa("true"), sa("false"));
        kind("number", true, (t, p) -> MigrateValue.parseNumber(t, pi(p, 0)), ia(0, 2, 0));
        kind("scale", true, (t, p) -> MigrateValue.setScale(t, pi(p, 0), pi(p, 1)), ia(0, 18), ia(0, 3, 1));
        kind("decimal", true, (t, p) -> MigrateValue.fitDecimal(t, pi(p, 0), pi(p, 1), pi(p, 2)), ia(1, 38), ia(0, 38), ia(0, 3, 1));
        kind("int", true, (t, p) -> MigrateValue.fitInt(t, Integer.parseInt(ps(p, 0)), ps(p, 1).equals("1")),
                ea("64", "8", "16", "32", "64"), ea("1", "0", "1"));
        kind("date", true, (t, p) -> parseDate(t).toString());
        kind("wareki", true, (t, p) -> MigrateCore.lib(() -> Wareki.parse(strip(t))).toString());
        kind("date_format", true, (t, p) -> DateText.formatDate(parseDate(t), ps(p, 0)), na(null));
        kind("year_month", true, (t, p) -> DateText.parseYearMonth(strip(t)));
        kind("wareki_format", true, (t, p) -> {
            LocalDate d = parseDate(t);
            Wareki.Style st = Wareki.Style.values()[pi(p, 0)];
            return MigrateCore.lib(() -> Wareki.format(d, st));
        }, ia(0, 3, 0));
        kind("hankaku", false, (t, p) -> MigrateCore.lib(() -> Kana.toHankaku(t, pi(p, 0))), ia(0, 15, 15));
        kind("zenkaku", false, (t, p) -> MigrateCore.lib(() -> Kana.toZenkaku(t, pi(p, 0))), ia(0, 15, 15));
        kind("hira2kata", false, (t, p) -> MigrateCore.lib(() -> Kana.hiraganaToKatakana(t)));
        kind("kata2hira", false, (t, p) -> MigrateCore.lib(() -> Kana.katakanaToHiragana(t)));
        kind("nayose_text", false, (t, p) -> MigrateCore.lib(() -> Nayose.normalizeText(t, pi(p, 0))), ia(0, 255, 63));
        kind("nayose_company", false, (t, p) -> MigrateCore.lib(() -> Nayose.normalizeCompany(t, pi(p, 0), pi(p, 1))),
                ia(0, 255, 63), ia(0, 2, 0));
        kind("nayose_person", false, (t, p) -> MigrateCore.lib(() -> Nayose.normalizePerson(t, pi(p, 0))), ia(0, 255, 63));
        kind("nayose_kana", false, (t, p) -> MigrateCore.lib(() -> Nayose.normalizeKana(t, pi(p, 0))), ia(0, 255, 63));
        kind("nayose_address", false, (t, p) -> MigrateCore.lib(() -> Nayose.normalizeAddress(t, pi(p, 0))), ia(0, 255, 63));
        kind("kanji", false, (t, p) -> MigrateCore.lib(() -> Nayose.standardKanji(t)));
        kind("phone", true, (t, p) -> MigrateCore.lib(() -> PhoneNumbers.formatPhone(strip(t))));
        kind("postal", true, (t, p) -> MigrateCore.lib(() -> PhoneNumbers.formatPostalCode(strip(t))));
        kind("cp932_safe", false, (t, p) -> MigrateCore.lib(() -> Cp932.toCp932Safe(t)));
        kind("code_normalize", false, (t, p) -> MigrateCore.lib(() -> CheckDigits.normalize(t)));
        kind("concat", false, null, sa(""));        // 複数の元の列をつなぐ（apply だけ）
    }

    /** 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは INVALID。 */
    private static Object[] normParams(String kind, List<String> params) {
        Kind k = KINDS.get(kind);
        if (k == null) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
        }
        ArgSpec[] spec = k.spec;
        if (params.size() > spec.length) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
        }
        Object[] out = new Object[spec.length];
        for (int i = 0; i < spec.length; i++) {
            ArgSpec sp = spec[i];
            if (i < params.size()) {
                String p = params.get(i);
                if (sp.type == 'I') {
                    if (!isDig(p) || p.length() > 9) {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    int v = Integer.parseInt(p);
                    if (v < sp.lo || v > sp.hi) {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    out[i] = Integer.valueOf(v);
                } else if (sp.type == 'E') {
                    if (!sp.cands.contains(p)) {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    out[i] = p;
                } else {
                    if (p.isEmpty() && sp.type == 'N') {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    out[i] = p;
                }
            } else {
                if (sp.type == 'I') {
                    if (!sp.hasIdef) {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    out[i] = Integer.valueOf((int) sp.idef);
                } else {
                    if (sp.sdef == null) {
                        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
                    }
                    out[i] = sp.sdef;
                }
            }
        }
        if (kind.equals("decimal") && pi(out, 1) > pi(out, 0)) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_PARAM);
        }
        return out;
    }

    private static String convertValue(String text, String kind, List<String> params) {
        Object[] p = normParams(kind, params);
        Kind k = KINDS.get(kind);
        if (k.fn == null) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CONCAT_NEEDS_TABLE);
        }
        if (k.readsNumber && MigrateCore.isBlank(text)) {
            return "";
        }
        MigrateCore.surrogateFree(text);
        return k.fn.apply(text, p);
    }

    // ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
    private static final class Rule {
        final String name;
        final List<Integer> srcs;
        final String kind;
        final Object[] params;

        Rule(String name, List<Integer> srcs, String kind, Object[] params) {
            this.name = name;
            this.srcs = srcs;
            this.kind = kind;
            this.params = params;
        }
    }

    private static List<Rule> prepDefs(List<List<String>> defs, int ncols) {
        if (defs.size() > MAX_COLS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_RULES);
        }
        if (defs.isEmpty()) {
            throw HikariKitError.invalid("defs:0", "不正な値です", MigrateErrorCodes.EMPTY_DEFS);
        }
        List<Rule> rules = new ArrayList<Rule>();
        int i = 0;
        for (List<String> r : defs) {
            i++;
            String w = "defs:" + i;
            if (r.size() < 3) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW);
            }
            String name = r.get(0);
            String src = r.get(1);
            String kind = r.get(2);
            if (!KINDS.containsKey(kind)) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW);
            }
            List<Integer> srcs = new ArrayList<Integer>();
            if (src.equals("0")) {
                if (!kind.equals("const")) {
                    throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW);
                }
            } else {
                List<String> parts = MigrateCore.splitStr(src, "+");
                if (parts.size() > 1 && !kind.equals("concat")) {
                    throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW);
                }
                for (String p : parts) {
                    if (!isDig(p) || p.length() > 4 || p.charAt(0) == '0' || Integer.parseInt(p) > MAX_COLS) {
                        throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE);
                    }
                    if (ncols > 0 && Integer.parseInt(p) > ncols) {
                        throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE);
                    }
                    srcs.add(Integer.valueOf(Integer.parseInt(p)));
                }
                if (parts.size() > MAX_LEN) {
                    throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_SOURCE);
                }
            }
            if (kind.equals("const") && !src.equals("0") && srcs.size() != 1) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_DEF_ROW);
            }
            Object[] params;
            try {
                params = normParams(kind, r.subList(3, r.size()));
            } catch (HikariKitError | HikariKitDateException e) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateCore.errorCodeOf(e));   // 引数の誤りの番号を引き継ぐ
            }
            rules.add(new Rule(name, srcs, kind, params));
        }
        return rules;
    }

    private static String applyRule(List<String> row, Rule rule) {
        if (rule.kind.equals("concat")) {
            for (Integer c : rule.srcs) {
                MigrateCore.surrogateFree(cell(row, c.intValue()));
            }
            StringBuilder sb = new StringBuilder();
            String sep = (String) rule.params[0];
            for (int j = 0; j < rule.srcs.size(); j++) {
                if (j > 0) {
                    sb.append(sep);
                }
                sb.append(cell(row, rule.srcs.get(j).intValue()));
            }
            return sb.toString();
        }
        String text = rule.srcs.isEmpty() ? "" : cell(row, rule.srcs.get(0).intValue());
        Kind spec = KINDS.get(rule.kind);
        if (spec.readsNumber && MigrateCore.isBlank(text)) {
            return "";
        }
        MigrateCore.surrogateFree(text);
        return spec.fn.apply(text, rule.params);
    }

    private static List<List<String>> convertTable(List<List<String>> table, List<Rule> rules, boolean header, int onError,
            List<List<String>> errs) {
        MigrateCore.checkTable(table);
        List<List<String>> out = new ArrayList<List<String>>();
        if (header && !table.isEmpty()) {
            List<String> h = new ArrayList<String>();
            for (Rule r : rules) {
                h.add(r.name);
            }
            out.add(h);
        }
        for (int ri = 1; ri <= table.size(); ri++) {
            if (header && ri == 1) {
                continue;
            }
            List<String> row = table.get(ri - 1);
            List<String> nw = new ArrayList<String>();
            int k = 0;
            for (Rule rule : rules) {
                k++;
                try {
                    nw.add(applyRule(row, rule));
                } catch (HikariKitError | HikariKitDateException e) {
                    if (errs != null) {
                        String src = rule.srcs.isEmpty() ? "" : cell(row, rule.srcs.get(0).intValue());
                        errs.add(Arrays.asList(String.valueOf(ri), String.valueOf(k), rule.name, MigrateCore.codeOf(e), src));
                    }
                    if (errs == null && onError == 0) {
                        throw MigrateCore.at(e, ri + ":" + k);
                    }
                    if (onError == 2 && !rule.srcs.isEmpty()) {
                        nw.add(cell(row, rule.srcs.get(0).intValue()));
                    } else {
                        nw.add("");
                    }
                }
            }
            out.add(nw);
        }
        return out;
    }

    private static int[] convOpts(String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header", "on_error");
        return new int[] {MigrateCore.optInt(o, "header", 0, 1, 0), MigrateCore.optInt(o, "on_error", 0, 2, 0)};
    }

    /** 値を 1 つ、名前で選んだ変換にかける。 */
    public static String value(String text, String kind, List<String> params) {
        try {
            return implValue(text, kind, params);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_VALUE, new Object[] {text, kind, params});
        }
    }

    private static String implValue(String text, String kind, List<String> params) {
        return convertValue(text, kind, params);
    }

    /** 変換の種類の一覧（名前順）。 */
    public static List<String> kinds() {
        return new ArrayList<String>(KINDS.keySet());
    }

    /** 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。 */
    public static List<List<String>> apply(List<List<String>> table, List<List<String>> defs, String options) {
        try {
            return implApply(table, defs, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_APPLY, new Object[] {table, defs, options});
        }
    }

    private static List<List<String>> implApply(List<List<String>> table, List<List<String>> defs, String options) {
        int[] o = convOpts(options);
        List<Rule> rules = prepDefs(defs, MigrateCore.width(table));
        return convertTable(table, rules, o[0] == 1, o[1], null);
    }

    /** 変換の定義の誤りを調べる。規則の数を返す。 */
    public static int checkDefs(List<List<String>> defs, int ncols) {
        try {
            return implCheckDefs(defs, ncols);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_CHECK_DEFS, new Object[] {defs, ncols});
        }
    }

    private static int implCheckDefs(List<List<String>> defs, int ncols) {
        if (ncols < 0) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_ARGUMENT);
        }
        return prepDefs(defs, ncols).size();
    }

    /** 変換で誤りになったセルの一覧（行|規則番号|名前|エラー|元の値。移行の報告書の材料）。 */
    public static List<List<String>> errors(List<List<String>> table, List<List<String>> defs, String options) {
        try {
            return implErrors(table, defs, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_ERRORS, new Object[] {table, defs, options});
        }
    }

    private static List<List<String>> implErrors(List<List<String>> table, List<List<String>> defs, String options) {
        int[] o = convOpts(options);
        List<Rule> rules = prepDefs(defs, MigrateCore.width(table));
        List<List<String>> errs = new ArrayList<List<String>>();
        convertTable(table, rules, o[0] == 1, 1, errs);
        return errs;
    }

    /** 表の 1 列だけを変換する。 */
    public static List<List<String>> applyColumn(List<List<String>> table, int col, String kind, List<String> params,
            String options) {
        try {
            return implApplyColumn(table, col, kind, params, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_APPLY_COLUMN, new Object[] {table, col, kind, params, options});
        }
    }

    private static List<List<String>> implApplyColumn(List<List<String>> table, int col, String kind, List<String> params, String options) {
        int[] o = convOpts(options);
        boolean header = o[0] == 1;
        MigrateCore.needCol(col);
        normParams(kind, params);
        if (KINDS.get(kind).fn == null) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CONCAT_NEEDS_TABLE);
        }
        MigrateCore.checkTable(table);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int ri = 1; ri <= table.size(); ri++) {
            List<String> row = new ArrayList<String>(table.get(ri - 1));
            if (!(header && ri == 1)) {
                String text = cell(row, col);
                String v;
                try {
                    v = convertValue(text, kind, params);
                } catch (HikariKitError | HikariKitDateException e) {
                    if (o[1] == 0) {
                        throw MigrateCore.at(e, ri + ":" + col);
                    }
                    v = o[1] == 2 ? text : "";
                }
                while (row.size() < col) {
                    row.add("");
                }
                row.set(col - 1, v);
            }
            out.add(row);
        }
        return out;
    }

    // ---- 桁あふれ・文字数あふれの検出
    private static final class Limit {
        final int col;
        final String kind;
        final int[] a;

        Limit(int col, String kind, int[] a) {
            this.col = col;
            this.kind = kind;
            this.a = a;
        }
    }

    private static int limitArgs(String k) {
        if (k.equals("chars") || k.equals("cp932") || k.equals("utf8")) {
            return 1;
        }
        if (k.equals("decimal") || k.equals("int")) {
            return 2;
        }
        return -1;
    }

    private static List<Limit> prepLimits(List<List<String>> limits) {
        if (limits.size() > MAX_COLS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_RULES);
        }
        List<Limit> out = new ArrayList<Limit>();
        int i = 0;
        for (List<String> r : limits) {
            i++;
            String w = "limits:" + i;
            if (r.size() < 3 || !isDig(r.get(0)) || r.get(0).length() > 4 || r.get(0).charAt(0) == '0'
                    || Integer.parseInt(r.get(0)) > MAX_COLS) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
            }
            String k = r.get(1);
            int na = limitArgs(k);
            if (na < 0 || r.size() != 2 + na) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
            }
            for (int j = 2; j < r.size(); j++) {
                if (!isDig(r.get(j)) || r.get(j).length() > 9) {
                    throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
                }
            }
            int[] a = new int[na];
            for (int j = 0; j < na; j++) {
                a[j] = Integer.parseInt(r.get(2 + j));
            }
            if (na == 1 && !(a[0] >= 1 && a[0] <= MAX_LEN)) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
            }
            if (k.equals("decimal") && !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0])) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
            }
            if (k.equals("int") && !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1))) {
                throw HikariKitError.invalid(w, "不正な値です", MigrateErrorCodes.BAD_LIMIT_ROW);
            }
            out.add(new Limit(Integer.parseInt(r.get(0)), k, a));
        }
        return out;
    }

    /** 桁あふれ・文字数あふれのセルを探す（行|列|種類|実際|上限）。 */
    public static List<List<String>> findOverflow(List<List<String>> table, List<List<String>> limits, String options) {
        try {
            return implFindOverflow(table, limits, options);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MigrateErrorCodes.LOOK_CONVERT_FIND_OVERFLOW, new Object[] {table, limits, options});
        }
    }

    private static List<List<String>> implFindOverflow(List<List<String>> table, List<List<String>> limits, String options) {
        Map<String, String> o = MigrateCore.parseOpts(options, "header");
        boolean header = MigrateCore.optInt(o, "header", 0, 1, 0) == 1;
        List<Limit> lim = prepLimits(limits);
        MigrateCore.checkTable(table);
        List<List<String>> out = new ArrayList<List<String>>();
        for (int ri = 1; ri <= table.size(); ri++) {
            if (header && ri == 1) {
                continue;
            }
            List<String> row = table.get(ri - 1);
            for (Limit l : lim) {
                String t = cell(row, l.col);
                String k = l.kind;
                boolean num = k.equals("decimal") || k.equals("int");
                if (num && MigrateCore.isBlank(t)) {
                    continue;
                }
                if (!num && t.isEmpty()) {
                    continue;
                }
                if (!num) {
                    int unit = Arrays.asList("chars", "cp932", "utf8").indexOf(k);
                    int n;
                    try {
                        n = MigrateCore.textLength(t, unit);
                    } catch (HikariKitError | HikariKitDateException e) {
                        out.add(Arrays.asList(String.valueOf(ri), String.valueOf(l.col), k, "-", String.valueOf(l.a[0])));
                        continue;
                    }
                    if (n > l.a[0]) {
                        out.add(Arrays.asList(String.valueOf(ri), String.valueOf(l.col), k, String.valueOf(n), String.valueOf(l.a[0])));
                    }
                } else if (k.equals("decimal")) {
                    try {
                        MigrateValue.fitDecimal(t, l.a[0], l.a[1], 0);      // 小数点以下は切り捨てて入るか
                    } catch (HikariKitError | HikariKitDateException e) {
                        out.add(Arrays.asList(String.valueOf(ri), String.valueOf(l.col), k, t, l.a[0] + "," + l.a[1]));
                    }
                } else {
                    try {
                        MigrateValue.fitInt(t, l.a[0], l.a[1] == 1);
                    } catch (HikariKitError | HikariKitDateException e) {
                        out.add(Arrays.asList(String.valueOf(ri), String.valueOf(l.col), k, t,
                                (l.a[1] == 1 ? "s" : "u") + l.a[0]));
                    }
                }
            }
        }
        return out;
    }
}
