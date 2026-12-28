package com.mileagetechno.hikarikit.migrate;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import com.mileagetechno.hikarikit.bizcore.Spec;
import com.mileagetechno.hikarikit.bizcore.Table;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.text.Cp932;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のクラス。公開 API ではない）。
 * 数のゆれの読み取り・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
 * 浮動小数点は使わない。エラーは {@link HikariKitError}（日付の部品の例外 {@link HikariKitDateException} はそのまま通す）。
 */
public final class MigrateCore {
    private MigrateCore() {
    }

    /** 表の行数の上限 */
    public static final int MAX_ROWS = 2000000;
    /** 列番号・定義の規則の数の上限 */
    public static final int MAX_COLS = 1000;
    /** 長さ・幅・桁位置の引数の上限 */
    public static final int MAX_LEN = 1000000;
    /** 小数の桁数の合計の上限 */
    public static final int MAX_DIGITS = 38;
    /** 合計の小数点以下の桁数の上限 */
    public static final int MAX_SCALE_SUM = 9;
    /** 64 ビット符号つき整数の最大（合計の答えの範囲） */
    public static final BigInteger I63 = BigInteger.valueOf(Long.MAX_VALUE);
    /** 一覧の要素数の上限 */
    public static final int MAX_LIST = 1000000;

    private static final BigInteger TEN = BigInteger.TEN;

    // ---------------------------------------------------------------- エラー

    /** エラーの種類。このモジュールの例外と日付の部品の例外だけ。ほかは null。 */
    public static ErrorKind kindOf(Throwable e) {
        if (e instanceof HikariKitError) {
            return ((HikariKitError) e).getKind();
        }
        if (e instanceof HikariKitDateException) {
            return ErrorKind.valueOf(((HikariKitDateException) e).getKind().name());
        }
        return null;
    }

    /** エラー番号。このモジュールの例外と日付の部品の例外のものを返す（ほかは null）。 */
    public static String errorCodeOf(Throwable e) {
        if (e instanceof HikariKitError) {
            return ((HikariKitError) e).getErrorCode();
        }
        if (e instanceof HikariKitDateException) {
            return ((HikariKitDateException) e).getErrorCode();
        }
        return null;
    }

    /** エラーを実行役の書き方（{@code !INVALID@場所} など）にする。 */
    public static String codeOf(RuntimeException e) {
        if (e instanceof HikariKitError) {
            return ((HikariKitError) e).code();
        }
        return "!" + kindOf(e).name();
    }

    /**
     * 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
     * RANGE は場所を付けない。PARSE（欄の中身が読めない）は INVALID@場所（場所を付けるのは INVALID だけ）。
     */
    public static HikariKitError at(RuntimeException e, String where) {
        ErrorKind k = kindOf(e);
        if (k == null) {
            throw e; // このモジュールの例外でも日付の例外でもない（そのまま通す）
        }
        String code = errorCodeOf(e);
        if (k == ErrorKind.RANGE) {
            return new HikariKitError(ErrorKind.RANGE, "", null, code);
        }
        if (k == ErrorKind.PARSE) {
            // 種類が INVALID に変わるので、元の番号（PARSE の番号）は引き継げない（番号の種類は 1 つ）
            k = ErrorKind.INVALID;
            code = MigrateErrorCodes.CELL_UNREADABLE;
        }
        return new HikariKitError(k, "", where, code);
    }

    /** 既存のモジュールの関数の呼び出し。 */
    public interface Call<T> {
        /** 呼び出す。 */
        T run();
    }

    /** 既存のモジュールの例外が持つエラー番号（{@code getErrorCode()}。無ければ null）。モジュールごとに例外の型が違うので、メソッド名で引く。 */
    private static String libErrorCode(IllegalArgumentException e) {
        try {
            Object c = e.getClass().getMethod("getErrorCode").invoke(e);
            return c instanceof String ? (String) c : null;
        } catch (ReflectiveOperationException ex) {
            return null;
        }
    }

    /** 既存のモジュールの関数を呼ぶ。そのモジュールの例外は INVALID にする（日付・このモジュールの例外はそのまま）。 */
    public static <T> T lib(Call<T> c) {
        try {
            return c.run();
        } catch (HikariKitError | HikariKitDateException e) {
            throw e;
        } catch (IllegalArgumentException e) {
            throw HikariKitError.invalid(null, "不正な値です", libErrorCode(e));   // そのモジュールの番号をそのまま引き継ぐ
        }
    }

    // ---------------------------------------------------------------- 文字列

    /** 空白として扱う文字（前後を取る・空の判定）: 半角空白・タブ・CR・LF・全角空白。 */
    public static boolean isWs(char c) {
        return c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　';
    }

    /** 前後の空白（{@link #isWs}）を取る。 */
    public static String strip(String s) {
        int a = 0;
        int b = s.length();
        while (a < b && isWs(s.charAt(a))) {
            a++;
        }
        while (b > a && isWs(s.charAt(b - 1))) {
            b--;
        }
        return s.substring(a, b);
    }

    /** 全角の英数字・記号を半角に（U+FF01〜U+FF5E・U+3000）。 */
    public static String foldWidth(String s) {
        return Table.fullwidthAsciiToHalf(s);
    }

    /** 英大文字だけを小文字に。 */
    public static String asciiLower(String s) {
        StringBuilder sb = null;
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= 'A' && c <= 'Z') {
                if (sb == null) {
                    sb = new StringBuilder(s);
                }
                sb.setCharAt(i, (char) (c + 32));
            }
        }
        return sb == null ? s : sb.toString();
    }

    /** 英小文字だけを大文字に。 */
    public static String asciiUpper(String s) {
        StringBuilder sb = null;
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c >= 'a' && c <= 'z') {
                if (sb == null) {
                    sb = new StringBuilder(s);
                }
                sb.setCharAt(i, (char) (c - 32));
            }
        }
        return sb == null ? s : sb.toString();
    }

    /** ASCII の数字だけで 1 文字以上か。 */
    public static boolean isDig(String s) {
        if (s.isEmpty()) {
            return false;
        }
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (c < '0' || c > '9') {
                return false;
            }
        }
        return true;
    }

    /** コードポイントの数。 */
    public static int cpLen(String s) {
        return s.codePointCount(0, s.length());
    }

    /** 文字列の比較（Unicode のコードポイント順。Python の文字列の比較と同じ）。 */
    public static int cmp(String a, String b) {
        int i = 0;
        int j = 0;
        while (i < a.length() && j < b.length()) {
            int x = a.codePointAt(i);
            int y = b.codePointAt(j);
            if (x != y) {
                return x < y ? -1 : 1;
            }
            i += Character.charCount(x);
            j += Character.charCount(y);
        }
        boolean ea = i >= a.length();
        boolean eb = j >= b.length();
        return ea == eb ? 0 : (ea ? -1 : 1);
    }

    /** 文字列の並びの比較（辞書順。要素はコードポイント順。Python のタプルの比較と同じ）。 */
    public static int cmpList(List<String> a, List<String> b) {
        int n = Math.min(a.size(), b.size());
        for (int i = 0; i < n; i++) {
            int c = cmp(a.get(i), b.get(i));
            if (c != 0) {
                return c;
            }
        }
        return Integer.compare(a.size(), b.size());
    }

    /** コードポイント順の比較器。 */
    public static final java.util.Comparator<String> CP_ORDER = new java.util.Comparator<String>() {
        @Override
        public int compare(String a, String b) {
            return cmp(a, b);
        }
    };

    /** 区切り文字列（空でない）で分ける（Python の str.split(delim) と同じ。正規表現は使わない）。 */
    public static List<String> splitStr(String s, String delim) {
        List<String> out = new ArrayList<String>();
        int start = 0;
        while (true) {
            int k = s.indexOf(delim, start);
            if (k < 0) {
                out.add(s.substring(start));
                return out;
            }
            out.add(s.substring(start, k));
            start = k + delim.length();
        }
    }

    /** 対になっていない（片方だけの）サロゲートがあれば INVALID。 */
    public static void surrogateFree(String s) {
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            if (Character.isHighSurrogate(c)) {
                if (i + 1 < s.length() && Character.isLowSurrogate(s.charAt(i + 1))) {
                    i++;
                } else {
                    throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.SURROGATE_CHAR);
                }
            } else if (Character.isLowSurrogate(c)) {
                throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.SURROGATE_CHAR);
            }
        }
    }

    // ---------------------------------------------------------------- spec（オプション）

    /** {@code 名前=値;…}（bizcore の spec と同じ決まり）。 */
    public static Map<String, String> parseOpts(String spec, String... allowed) {
        return Spec.parse(spec, allowed);
    }

    /** 必須の名前つき。 */
    public static Map<String, String> parseOptsReq(String spec, String[] allowed, String... required) {
        return Spec.parse(spec, Arrays.asList(allowed), Arrays.asList(required));
    }

    /** spec の整数（{@code -?[0-9]+}・18 桁まで）。無ければ dflt。形・範囲の誤りは INVALID@名前。 */
    public static int optInt(Map<String, String> o, String name, long lo, long hi, long dflt) {
        return (int) Spec.specInt(o, name, Long.valueOf(lo), Long.valueOf(hi), dflt);
    }

    /** {@code 1,3,5} の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは INVALID@名前。 */
    public static List<Integer> optCols(Map<String, String> o, String name, int maxn) {
        if (!o.containsKey(name)) {
            return null;
        }
        return parseCols(o.get(name), name, maxn);
    }

    /** 列番号の並び。 */
    public static List<Integer> parseCols(String v, String where, int maxn) {
        List<String> parts = splitStr(v, ",");
        if (parts.size() > maxn) {
            throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST);
        }
        List<Integer> out = new ArrayList<Integer>();
        for (String p : parts) {
            if (!isDig(p) || p.length() > 4 || p.charAt(0) == '0') {
                throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST);
            }
            int n = Integer.parseInt(p);
            if (n < 1 || n > MAX_COLS || out.contains(Integer.valueOf(n))) {
                throw HikariKitError.invalid(where, "不正な値です", MigrateErrorCodes.BAD_COLUMN_LIST);
            }
            out.add(Integer.valueOf(n));
        }
        return out;
    }

    // ---------------------------------------------------------------- 表

    /** 行番号つきの行。 */
    public static final class IRow {
        /** 1 始まりの行番号 */
        public final int idx;
        /** 行のセル */
        public final List<String> cells;

        IRow(int idx, List<String> cells) {
            this.idx = idx;
            this.cells = cells;
        }
    }

    /** 表の行数が上限を超えたら RANGE。 */
    public static void checkTable(List<List<String>> t) {
        if (t.size() > MAX_ROWS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.TOO_MANY_ROWS);
        }
    }

    /** 1 始まりの列番号のセル。行が短ければ空。 */
    public static String cell(List<String> row, int c) {
        return c <= row.size() ? row.get(c - 1) : "";
    }

    /** 表の最大の幅。 */
    public static int width(List<List<String>> t) {
        int w = 0;
        for (List<String> r : t) {
            if (r.size() > w) {
                w = r.size();
            }
        }
        return w;
    }

    /** 列番号の検査（1 未満は INVALID・1000 超は RANGE）。 */
    public static int needCol(int c) {
        if (c < 1) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_COLUMN_NUMBER);
        }
        if (c > MAX_COLS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.COLUMN_TOO_LARGE);
        }
        return c;
    }

    /** 見出しを除いたデータ行（行番号つき）。 */
    public static List<IRow> dataRows(List<List<String>> table, boolean header) {
        checkTable(table);
        List<IRow> out = new ArrayList<IRow>();
        for (int i = 1; i <= table.size(); i++) {
            if (header && i == 1) {
                continue;
            }
            out.add(new IRow(i, table.get(i - 1)));
        }
        return out;
    }

    /**
     * 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）。
     */
    public static String foldKey(String s, int flags) {
        if ((flags & 2) != 0) {
            s = foldWidth(s);
        }
        if ((flags & 1) != 0) {
            s = strip(s);
        }
        if ((flags & 4) != 0) {
            s = asciiLower(s);
        }
        return s;
    }

    // ---------------------------------------------------------------- 10 進数（整数 × 10^-scale）

    /** 小数（符号つき整数と小数点以下の桁数）。 */
    public static final class Dec {
        /** 10^scale 倍の整数 */
        public final BigInteger v;
        /** 小数点以下の桁数 */
        public final int s;

        /** 作る。 */
        public Dec(BigInteger v, int s) {
            this.v = v;
            this.s = s;
        }
    }

    /**
     * 数のゆれを読んで {@link Dec} にする。受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）:
     * {@code 1234 1,234（3 桁区切りだけ）12.50 +5 -5 −5 △5 ▲5 (1,234) ¥1,234 1,234円 5-（末尾のマイナス）-¥5}。
     * 負の印は 1 つだけ。読めないと PARSE、桁が 38 を超えると RANGE。
     * mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば INVALID）・2 小数点以下の末尾の 0 を落とす。
     */
    public static Dec readNumber(String text, int mode) {
        String s = foldWidth(text);
        s = s.replace('−', '-').replace('￥', '¥');
        s = strip(s);
        int neg = 0;
        if (s.length() >= 2 && s.charAt(0) == '(' && s.charAt(s.length() - 1) == ')') {
            neg++;
            s = strip(s.substring(1, s.length() - 1));
        }
        if (s.length() > 0 && (s.charAt(0) == '△' || s.charAt(0) == '▲')) {
            neg++;
            s = strip(s.substring(1));
        }
        if (s.length() > 0 && (s.charAt(0) == '+' || s.charAt(0) == '-')) {
            if (s.charAt(0) == '-') {
                neg++;
            }
            s = strip(s.substring(1));
        }
        if (s.length() > 0 && s.charAt(0) == '¥') {
            s = strip(s.substring(1));
            if (s.length() > 0 && (s.charAt(0) == '+' || s.charAt(0) == '-')) {
                if (s.charAt(0) == '-') {
                    neg++;
                }
                s = strip(s.substring(1));
            }
        }
        if (s.endsWith("円")) {
            s = strip(s.substring(0, s.length() - 1));
        }
        if (s.endsWith("-")) {
            neg++;
            s = strip(s.substring(0, s.length() - 1));
        }
        if (neg > 1 || s.isEmpty()) {
            throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE);
        }
        String ip;
        String fp;
        int dot = s.indexOf('.');
        if (dot >= 0) {
            ip = s.substring(0, dot);
            fp = s.substring(dot + 1);
            if (!isDig(fp)) {
                throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE);
            }
        } else {
            ip = s;
            fp = "";
        }
        if (ip.indexOf(',') >= 0) {
            List<String> g = splitStr(ip, ",");
            boolean ok = g.get(0).length() >= 1 && g.get(0).length() <= 3;
            for (int i = 1; i < g.size() && ok; i++) {
                ok = g.get(i).length() == 3;
            }
            for (int i = 0; i < g.size() && ok; i++) {
                ok = isDig(g.get(i));
            }
            if (!ok) {
                throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE);
            }
            StringBuilder sb = new StringBuilder();
            for (String x : g) {
                sb.append(x);
            }
            ip = sb.toString();
        }
        if (!isDig(ip)) {
            throw HikariKitError.parse("読み取れません", null, MigrateErrorCodes.NUMBER_UNREADABLE);
        }
        int z = 0;
        while (z < ip.length() && ip.charAt(z) == '0') {
            z++;
        }
        ip = z == ip.length() ? "0" : ip.substring(z);
        if (mode == 2) {
            int e = fp.length();
            while (e > 0 && fp.charAt(e - 1) == '0') {
                e--;
            }
            fp = fp.substring(0, e);
        } else if (mode == 1) {
            for (int i = 0; i < fp.length(); i++) {
                if (fp.charAt(i) != '0') {
                    throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.NOT_WHOLE_NUMBER);
                }
            }
            fp = "";
        }
        int digits = (ip.equals("0") ? 0 : ip.length()) + fp.length();      // 整数部が 0 だけなら 0 桁と数える
        if (digits > MAX_DIGITS) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.NUMBER_TOO_LONG);
        }
        BigInteger v = new BigInteger(ip + fp);
        return new Dec(neg > 0 && v.signum() != 0 ? v.negate() : v, fp.length());
    }

    /** 10^scale 倍の整数を小数の文字列にする。 */
    public static String fmtDec(BigInteger v, int scale) {
        String a = v.abs().toString();
        StringBuilder sb = new StringBuilder();
        for (int i = a.length(); i < scale + 1; i++) {
            sb.append('0');
        }
        sb.append(a);
        String s = sb.toString();
        String body = scale == 0 ? s : s.substring(0, s.length() - scale) + "." + s.substring(s.length() - scale);
        return v.signum() < 0 ? "-" + body : body;
    }

    /** 桁数を s から newScale にそろえる（増やすときは 0 を足し、減らすときは端数処理 mode）。 */
    public static BigInteger rescale(BigInteger v, int s, int newScale, int mode) {
        if (newScale >= s) {
            return v.multiply(TEN.pow(newScale - s));
        }
        return Num.roundDiv(v, TEN.pow(s - newScale), mode);
    }

    /** 絶対値の 10 進の桁数。 */
    public static int ndigits(BigInteger v) {
        return v.abs().toString().length();
    }

    /** 2 つの小数の比較（-1・0・1）。 */
    public static int decCmp(Dec a, Dec b) {
        return decCmp(a.v, a.s, b.v, b.s);
    }

    /** 2 つの小数の比較（-1・0・1）。 */
    public static int decCmp(BigInteger va, int sa, BigInteger vb, int sb) {
        int s = Math.max(sa, sb);
        BigInteger x = va.multiply(TEN.pow(s - sa));
        BigInteger y = vb.multiply(TEN.pow(s - sb));
        return x.compareTo(y);
    }

    // ---------------------------------------------------------------- 空・真偽のゆれ

    private static final Set<String> BLANK_TOKENS = new HashSet<String>(Arrays.asList("", "null", "nil", "n/a", "-", "--", "\\n"));
    private static final Set<String> TRUE_TOKENS = new HashSet<String>(Arrays.asList("1", "y", "yes", "true", "t", "on",
            "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真"));
    private static final Set<String> FALSE_TOKENS = new HashSet<String>(Arrays.asList("0", "n", "no", "false", "f", "off",
            "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽"));

    private static String tok(String s) {
        return asciiLower(strip(foldWidth(s)));
    }

    /** 空のゆれ（空・NULL・-・n/a など）か。 */
    public static boolean isBlank(String text) {
        return BLANK_TOKENS.contains(tok(text));
    }

    /** 真偽のゆれを読む。空のゆれなら null。読めなければ INVALID。 */
    public static Boolean parseBool(String text) {
        String t = tok(text);
        if (BLANK_TOKENS.contains(t)) {
            return null;
        }
        if (TRUE_TOKENS.contains(t)) {
            return Boolean.TRUE;
        }
        if (FALSE_TOKENS.contains(t)) {
            return Boolean.FALSE;
        }
        throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.BAD_BOOL);
    }

    // ---------------------------------------------------------------- 長さ・文字

    /** 1 文字の長さ。unit 0 文字数・1 CP932 のバイト数（表せなければ INVALID）・2 UTF-8 のバイト数。 */
    public static int charLen(int cp, int unit) {
        if (unit == 0) {
            return 1;
        }
        if (unit == 2) {
            return cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4;
        }
        if (!Cp932.isCp932Char(cp)) {
            throw HikariKitError.invalid(null, "不正な値です", MigrateErrorCodes.CHAR_NOT_CP932);
        }
        return (cp <= 0x7F || (cp >= 0xFF61 && cp <= 0xFF9F)) ? 1 : 2;
    }

    /** 文字列の長さ（unit は {@link #charLen}）。 */
    public static int textLength(String s, int unit) {
        int n = 0;
        for (int i = 0; i < s.length();) {
            int cp = s.codePointAt(i);
            i += Character.charCount(cp);
            n += charLen(cp, unit);
        }
        return n;
    }

    /**
     * 小数の合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると RANGE。
     * check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき RANGE（答えだけを確かめる）。
     * check でない（等しいかを調べるだけの）ときは大きさを見ない。
     */
    public static Dec sumScaled(List<Dec> vals, boolean check) {
        int sc = 0;
        for (Dec d : vals) {
            if (d.s > sc) {
                sc = d.s;
            }
        }
        if (sc > MAX_SCALE_SUM) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SCALE_TOO_LARGE);
        }
        BigInteger total = BigInteger.ZERO;
        for (Dec d : vals) {
            total = total.add(d.v.multiply(TEN.pow(sc - d.s)));
        }
        if (check && total.abs().compareTo(I63) > 0) {
            throw HikariKitError.range("範囲の外です", MigrateErrorCodes.SUM_OUT_OF_RANGE);
        }
        return new Dec(total, sc);
    }
}
