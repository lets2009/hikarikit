package com.mileagetechno.hikarikit.validate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_COLS;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.MAX_LEN;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.isDig;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.strip;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.datestext.DateText;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import com.mileagetechno.hikarikit.migrate.MigrateCore.Dec;
import com.mileagetechno.hikarikit.number.CheckDigits;
import com.mileagetechno.hikarikit.number.PhoneNumbers;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

/** 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（関数 id {@code validate.rule.*}）。 */
public final class RuleCheck {
    private RuleCheck() {
    }

    /** 理由の番号と日本語。 */
    static final Map<Integer, String> REASONS = new TreeMap<Integer, String>();

    private static void reason(int k, String v) {
        REASONS.put(Integer.valueOf(k), v);
    }

    static {
        reason(101, "必須項目が空です");
        reason(111, "整数ではありません");
        reason(112, "小数の形（桁数・小数点以下の桁数）が違います");
        reason(113, "日付として読めません");
        reason(114, "時刻として読めません");
        reason(115, "年月として読めません");
        reason(116, "真偽の値として読めません");
        reason(117, "郵便番号の形ではありません");
        reason(118, "電話番号として読めません");
        reason(119, "メールアドレスの形ではありません");
        reason(120, "使えない文字が含まれています");
        reason(121, "CP932 で表せない文字が含まれています");
        reason(131, "個人番号として正しくありません");
        reason(132, "法人番号として正しくありません");
        reason(133, "適格請求書発行事業者の登録番号として正しくありません");
        reason(134, "GTIN（JAN）として正しくありません");
        reason(135, "検査数字（Luhn）が合いません");
        reason(141, "長すぎます");
        reason(142, "短すぎます");
        reason(143, "長さが決まりと違います");
        reason(151, "最小値より小さいです");
        reason(152, "最大値より大きいです");
        reason(153, "日付が早すぎます");
        reason(154, "日付が遅すぎます");
        reason(161, "形式（マスク）に合いません");
        reason(162, "先頭が決まりと違います");
        reason(163, "末尾が決まりと違います");
        reason(171, "選べる値にありません");
        reason(172, "使えない値です");
        reason(181, "前の列が後の列より大きいです");
        reason(182, "前の列が後の列以上です");
        reason(183, "2 つの列が同じではありません");
        reason(184, "2 つの列が同じです");
        reason(185, "値を比べられません");
        reason(186, "合計が各列の和と合いません");
        reason(187, "合計が積と合いません");
        reason(188, "条件の列が決まった値のとき、必須の列が空です");
        reason(189, "どの列も空です（どれか 1 つは必要）");
        reason(191, "参照先にありません");
        reason(201, "合計が明細の和と合いません");
        reason(202, "明細に対応する合計がありません");
        reason(203, "金額として読めません");
    }

    /** 理由の日本語（無ければ空）。 */
    static String reasonOf(int code) {
        String s = REASONS.get(Integer.valueOf(code));
        return s == null ? "" : s;
    }

    /** 検査の引数の種類。 */
    private enum P { INT, SN, DEC, DATE, MASK, LIST }

    /** 検査（値と整えた引数 → 合格なら真）。 */
    private interface Check {
        boolean run(String v, Object[] p);
    }

    /** 検査の種類（規則）の定義。 */
    static final class Def {
        final P[] spec;
        final long[] lo;
        final long[] hi;
        final long[] dflt;       // Long.MIN_VALUE は既定なし
        final int reason;
        final Check fn;

        Def(P[] spec, long[] lo, long[] hi, long[] dflt, int reason, Check fn) {
            this.spec = spec;
            this.lo = lo;
            this.hi = hi;
            this.dflt = dflt;
            this.reason = reason;
            this.fn = fn;
        }
    }

    private static final Map<String, Def> RULES = new TreeMap<String, Def>();
    private static final long NONE = Long.MIN_VALUE;

    private static void rule(String name, int reason, Check fn, P... spec) {
        int n = spec.length;
        long[] lo = new long[n];
        long[] hi = new long[n];
        long[] d = new long[n];
        Arrays.fill(d, NONE);
        RULES.put(name, new Def(spec, lo, hi, d, reason, fn));
    }

    /** 整数の引数の範囲・既定を設定する。 */
    private static void ints(String name, int idx, long lo, long hi, long dflt) {
        Def d = RULES.get(name);
        d.lo[idx] = lo;
        d.hi[idx] = hi;
        d.dflt[idx] = dflt;
    }

    private static int pi(Object[] p, int k) {
        return ((Integer) p[k]).intValue();
    }

    private static String ps(Object[] p, int k) {
        return (String) p[k];
    }

    private static Integer lenOf(String v, int unit) {
        try {
            return Integer.valueOf(MigrateCore.textLength(v, unit));
        } catch (HikariKitError | HikariKitDateException e) {
            return null;
        }
    }

    /** 日付を ISO の文字列にする（読めなければ null）。 */
    static String dateIso(String v) {
        try {
            return DateText.parseDate(strip(v)).toString();
        } catch (HikariKitError | HikariKitDateException e) {
            return null;
        }
    }

    private static boolean boolOk(String v) {
        try {
            return MigrateCore.parseBool(v) != null;
        } catch (HikariKitError | HikariKitDateException e) {
            return false;
        }
    }

    /** 数の比較（読めなければ null）。 */
    private static Integer numCmp(String v, Dec bound) {
        try {
            return Integer.valueOf(MigrateCore.decCmp(MigrateCore.readNumber(v, 0), bound));
        } catch (HikariKitError | HikariKitDateException e) {
            return null;
        }
    }

    static {
        rule("required", 101, null);
        rule("int", 111, (v, p) -> ValueCheck.isInteger(v));
        rule("decimal", 112, (v, p) -> ValueCheck.isDecimal(v, pi(p, 0), pi(p, 1)), P.INT, P.INT);
        ints("decimal", 0, 1, 38, NONE);
        ints("decimal", 1, 0, 38, NONE);
        rule("date", 113, (v, p) -> ValueCheck.isDate(v, pi(p, 0)), P.INT);
        ints("date", 0, 0, 2, 0);
        rule("time", 114, (v, p) -> ValueCheck.isTime(v, pi(p, 0)), P.INT);
        ints("time", 0, 0, 2, 0);
        rule("yearmonth", 115, (v, p) -> ValueCheck.isYearMonth(v));
        rule("bool", 116, (v, p) -> boolOk(v));
        rule("postal", 117, (v, p) -> ValueCheck.isPostal(v, pi(p, 0)), P.INT);
        ints("postal", 0, 0, 1, 0);
        rule("phone", 118, (v, p) -> PhoneNumbers.isValidPhone(v));
        rule("email", 119, (v, p) -> ValueCheck.isEmail(v, pi(p, 0)), P.INT);
        ints("email", 0, 0, 1, 0);
        rule("charset", 120, (v, p) -> ValueCheck.isCharset(v, pi(p, 0)), P.INT);
        ints("charset", 0, 1, 2047, NONE);
        rule("cp932", 121, (v, p) -> lenOf(v, 1) != null);
        rule("mynumber", 131, (v, p) -> CheckDigits.isValidMyNumber(v));
        rule("corpno", 132, (v, p) -> CheckDigits.isValidCorporateNumber(v));
        rule("invoice", 133, (v, p) -> CheckDigits.isValidInvoiceNumber(v));
        rule("gtin", 134, (v, p) -> CheckDigits.isValidGtin(v));
        rule("luhn", 135, (v, p) -> CheckDigits.isValidLuhn(v));
        rule("maxlen", 141, (v, p) -> {
            Integer n = lenOf(v, pi(p, 1));
            return n != null && n.intValue() <= pi(p, 0);
        }, P.INT, P.INT);
        ints("maxlen", 0, 0, MAX_LEN, NONE);
        ints("maxlen", 1, 0, 2, 0);
        rule("minlen", 142, (v, p) -> {
            Integer n = lenOf(v, pi(p, 1));
            return n != null && n.intValue() >= pi(p, 0);
        }, P.INT, P.INT);
        ints("minlen", 0, 0, MAX_LEN, NONE);
        ints("minlen", 1, 0, 2, 0);
        rule("len", 143, (v, p) -> {
            Integer n = lenOf(v, pi(p, 1));
            return n != null && n.intValue() == pi(p, 0);
        }, P.INT, P.INT);
        ints("len", 0, 0, MAX_LEN, NONE);
        ints("len", 1, 0, 2, 0);
        rule("min", 151, (v, p) -> {
            Integer c = numCmp(v, (Dec) p[0]);
            return c != null && c.intValue() >= 0;
        }, P.DEC);
        rule("max", 152, (v, p) -> {
            Integer c = numCmp(v, (Dec) p[0]);
            return c != null && c.intValue() <= 0;
        }, P.DEC);
        rule("datemin", 153, (v, p) -> {
            String d = dateIso(v);
            return d != null && MigrateCore.cmp(d, ps(p, 0)) >= 0;
        }, P.DATE);
        rule("datemax", 154, (v, p) -> {
            String d = dateIso(v);
            return d != null && MigrateCore.cmp(d, ps(p, 0)) <= 0;
        }, P.DATE);
        rule("mask", 161, (v, p) -> ValueCheck.matchesMask(v, ps(p, 0)), P.MASK);
        rule("prefix", 162, (v, p) -> v.startsWith(ps(p, 0)), P.SN);
        rule("suffix", 163, (v, p) -> v.endsWith(ps(p, 0)), P.SN);
        rule("in", 171, (v, p) -> {
            for (Object x : p) {
                if (v.equals(x)) {
                    return true;
                }
            }
            return false;
        }, P.LIST);
        rule("notin", 172, (v, p) -> {
            for (Object x : p) {
                if (v.equals(x)) {
                    return false;
                }
            }
            return true;
        }, P.LIST);
    }

    /** 検査の種類の理由の番号。 */
    static int reasonOfKind(String kind) {
        return RULES.get(kind).reason;
    }

    /** 規則の引数の並びを検査して型つきの並びにする。誤りは INVALID（bound の読み取りの誤りはその種類）。 */
    static Object[] normRuleParams(String kind, List<String> params) {
        Def d = RULES.get(kind);
        if (d == null) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.UNKNOWN_RULE);
        }
        P[] spec = d.spec;
        if (spec.length == 1 && spec[0] == P.LIST) {
            if (params.isEmpty()) {
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
            }
            return params.toArray(new Object[0]);
        }
        if (params.size() > spec.length) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
        }
        Object[] out = new Object[spec.length];
        for (int i = 0; i < spec.length; i++) {
            if (i >= params.size()) {
                if (spec[i] == P.INT && d.dflt[i] != NONE) {
                    out[i] = Integer.valueOf((int) d.dflt[i]);
                    continue;
                }
                throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
            }
            String p = params.get(i);
            switch (spec[i]) {
                case DEC:
                    out[i] = MigrateCore.readNumber(p, 0);
                    break;
                case DATE:
                    if (ValueCheck.dateParts(p, "-") == null) {
                        throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
                    }
                    out[i] = p;
                    break;
                case MASK:
                    ValueCheck.maskParse(p);
                    if (p.isEmpty()) {
                        throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK);
                    }
                    out[i] = p;
                    break;
                case INT:
                    if (!isDig(p) || p.length() > 9) {
                        throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
                    }
                    int v = Integer.parseInt(p);
                    if (v < d.lo[i] || v > d.hi[i]) {
                        throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
                    }
                    out[i] = Integer.valueOf(v);
                    break;
                default:
                    if (p.isEmpty()) {
                        throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
                    }
                    out[i] = p;
                    break;
            }
        }
        if (kind.equals("decimal") && pi(out, 1) > pi(out, 0)) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_RULE_PARAM);
        }
        return out;
    }

    /** 値を検査の種類 1 つで調べる（required 以外）。 */
    static boolean runRule(String kind, String v, Object[] p) {
        return RULES.get(kind).fn.run(v, p);
    }

    /**
     * 規則の本体を守りつきで流す。本体は読めない値を false で返す作りなので、例外は今は出ない（乱数 900 万件で確認）。
     * 将来の規則が例外を投げても、その値を「不合格」として検査を続ける（手本の Python と同じ守り）。
     * 到達しない守りなので網羅率から外す（build/verify/coverage_exclusions_java.txt）。
     */
    @com.mileagetechno.hikarikit.bizcore.UnreachableGenerated
    static boolean runRuleSafe(String kind, String v, Object[] p) {
        try {
            return runRule(kind, v, p);
        } catch (HikariKitError | HikariKitDateException e) {
            return false;
        }
    }

    /** 列ごとの規則の使い方。 */
    static final class Use {
        final String kind;
        final Object[] params;

        Use(String kind, Object[] params) {
            this.kind = kind;
            this.params = params;
        }
    }

    /** 検査の定義の表（列|種類|引数…）を、列ごとの規則にする。 */
    static Map<Integer, List<Use>> prepRules(List<List<String>> rules) {
        if (rules.size() > 10000) {
            throw HikariKitError.range("範囲の外です", ValidateErrorCodes.TOO_MANY_RULES);
        }
        Map<Integer, List<Use>> cols = new TreeMap<Integer, List<Use>>();
        int i = 0;
        for (List<String> r : rules) {
            i++;
            String w = "rules:" + i;
            if (r.size() < 2 || !isDig(r.get(0)) || r.get(0).length() > 4 || r.get(0).charAt(0) == '0'
                    || Integer.parseInt(r.get(0)) > MAX_COLS) {
                throw HikariKitError.invalid(w, "不正な値です", ValidateErrorCodes.BAD_RULE_ROW);
            }
            Object[] p;
            try {
                p = normRuleParams(r.get(1), r.subList(2, r.size()));
            } catch (HikariKitError e) {
                // INVALID の誤りは番号を引き継ぐ。RANGE・PARSE（数の読み取り）は種類が変わるので、この行の番号にする
                throw HikariKitError.invalid(w, "不正な値です", e.getKind() == ErrorKind.INVALID ? e.getErrorCode() : ValidateErrorCodes.BAD_RULE_ROW);
            } catch (HikariKitDateException e) {
                throw HikariKitError.invalid(w, "不正な値です", e.getKind() == HikariKitDateException.Kind.INVALID ? e.getErrorCode() : ValidateErrorCodes.BAD_RULE_ROW);
            }
            Integer c = Integer.valueOf(Integer.parseInt(r.get(0)));
            List<Use> l = cols.get(c);
            if (l == null) {
                l = new ArrayList<Use>();
                cols.put(c, l);
            }
            l.add(new Use(r.get(1), p));
        }
        return cols;
    }

    /** 理由の番号と日本語の一覧。 */
    public static List<List<String>> reasons() {
        List<List<String>> out = new ArrayList<List<String>>();
        for (Map.Entry<Integer, String> e : REASONS.entrySet()) {
            out.add(new ArrayList<String>(Arrays.asList(String.valueOf(e.getKey()), e.getValue())));
        }
        return out;
    }

    /** 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。 */
    public static int checkValue(String text, String kind, List<String> params) {
        try {
            return implCheckValue(text, kind, params);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_RULE_CHECK_VALUE, new Object[] {text, kind, params});
        }
    }

    private static int implCheckValue(String text, String kind, List<String> params) {
        Object[] p = normRuleParams(kind, params);
        if (kind.equals("required")) {
            return strip(text).isEmpty() ? 101 : 0;
        }
        if (strip(text).isEmpty()) {
            return 0;
        }
        return runRuleSafe(kind, text, p) ? 0 : RULES.get(kind).reason;
    }

    /** 検査の定義の誤りを調べる。規則の数を返す。 */
    public static int checkRules(List<List<String>> rules) {
        try {
            return implCheckRules(rules);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_RULE_CHECK_RULES, new Object[] {rules});
        }
    }

    private static int implCheckRules(List<List<String>> rules) {
        prepRules(rules);
        return rules.size();
    }
}
