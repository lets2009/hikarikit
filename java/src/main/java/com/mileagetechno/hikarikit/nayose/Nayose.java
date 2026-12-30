package com.mileagetechno.hikarikit.nayose;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 名寄せの土台になる正規化（ゆれをそろえる）。手順は 説明書_名寄せモジュール.md。
 *
 * <p>表（幅・互換・旧字体・法人格・カナ）は {@link NayoseTables} に埋め込んである。
 * Java の {@code java.text.Normalizer} は使わない（全言語で同じ結果にするため）。
 * 文字は Unicode の符号位置（コードポイント）で扱うので、𠮷 のような 4 バイトの文字も 1 文字。</p>
 */
public final class Nayose {

    /** 英数字・記号は半角、カナは全角にそろえる */
    public static final int WIDTH = 1;
    /** 囲み文字・単位記号・互換漢字などを分解する */
    public static final int COMPAT = 2;
    /** 旧字体・異体字を標準の字にする */
    public static final int KANJI = 4;
    /** 空白を取り除く */
    public static final int SPACE = 8;
    /** 英字を大文字にそろえる */
    public static final int CASE = 16;
    /** ハイフン・長音・ダッシュの類を 1 種類にそろえる */
    public static final int HYPHEN = 32;
    /** 中黒・読点・括弧などの区切り記号を取り除く */
    public static final int SYMBOL = 64;
    /** カナのゆれを吸収する */
    public static final int KANA_LOOSE = 128;
    /** WIDTH | COMPAT | KANJI | SPACE | CASE | HYPHEN */
    public static final int STANDARD = 63;
    /** 全部 */
    public static final int LOOSE = 255;

    /** corp_mode：法人格はそのまま */
    public static final int CORP_KEEP = 0;
    /** corp_mode：法人格を取り除く */
    public static final int CORP_REMOVE = 1;
    /** corp_mode：法人格を正式名に統一する */
    public static final int CORP_UNIFY = 2;

    private static final Map<Integer, int[]> COMPAT_MAP = new HashMap<>();
    private static final Map<Integer, Integer> WIDE_MAP = new HashMap<>();
    private static final Map<Integer, Integer> NARROW_MAP = new HashMap<>();
    private static final Map<Long, Integer> COMPOSE_MAP = new HashMap<>();
    private static final Map<Integer, Integer> KANJI_MAP = new HashMap<>();
    private static final Map<Integer, Integer> KANA_FIRST = new HashMap<>();
    private static final Map<Integer, Integer> KANA_SMALL = new HashMap<>();
    private static final Map<Integer, Integer> KANA_VOICE = new HashMap<>();
    private static final Set<Integer> SYMBOLS = new HashSet<>();
    private static final Set<Integer> HYPHENS = new HashSet<>();
    private static final Set<Integer> SPACES = new HashSet<>();
    private static final List<Object[]> CORP_VARIANTS = new ArrayList<>(); // {int[] 文字列, Integer 種類, Character 位置}
    private static final Map<Integer, int[]> CORP_FORMAL = new HashMap<>();

    static {
        for (String chunk : NayoseTables.COMPAT) {
            for (String line : chunk.split("\n")) {
                if (line.isEmpty()) {
                    continue;
                }
                String[] f = line.split(";");
                int cp = Integer.parseInt(f[0], 16);
                int[] to = hexList(f[2]);
                switch (f[1]) {
                    case "wide":
                        WIDE_MAP.put(cp, to[0]);
                        break;
                    case "narrow":
                        NARROW_MAP.put(cp, to[0]);
                        break;
                    case "compose":
                        COMPOSE_MAP.put(((long) to[0] << 32) | to[1], cp);
                        break;
                    default:
                        COMPAT_MAP.put(cp, to);
                        break;
                }
            }
        }
        for (String chunk : NayoseTables.KANJI) {
            for (String line : chunk.split("\n")) {
                if (line.isEmpty()) {
                    continue;
                }
                String[] f = line.split(";");
                KANJI_MAP.put(Integer.parseInt(f[0], 16), Integer.parseInt(f[1], 16));
            }
        }
        for (String chunk : NayoseTables.KANA) {
            for (String line : chunk.split("\n")) {
                if (line.isEmpty()) {
                    continue;
                }
                String[] f = line.split(";");
                Map<Integer, Integer> m = f[0].equals("first") ? KANA_FIRST : f[0].equals("small") ? KANA_SMALL : KANA_VOICE;
                m.put(Integer.parseInt(f[1], 16), Integer.parseInt(f[2], 16));
            }
        }
        for (String chunk : NayoseTables.CORP) {
            for (String line : chunk.split("\n")) {
                if (line.isEmpty()) {
                    continue;
                }
                String[] f = line.split(";", -1);
                int id = Integer.parseInt(f[0]);
                int[] formal = hexList(f[1]);
                CORP_FORMAL.put(id, formal);
                String zengin = f[3];
                List<Object[]> add = new ArrayList<>();
                add.add(new Object[] {formal, id, 'A'});
                if (!f[2].isEmpty()) {
                    for (String sh : f[2].split("\\|")) {
                        add.add(new Object[] {wrap('(', hexList(sh), ')'), id, 'A'});
                    }
                }
                if (!zengin.isEmpty()) {
                    int[] z = hexList(zengin);
                    add.add(new Object[] {wrap(-1, z, ')'), id, 'F'});
                    add.add(new Object[] {wrap('(', z, -1), id, 'B'});
                }
                for (Object[] v : add) {
                    // 検出に使う形（COMPAT | WIDTH | KANJI をかけたもの）
                    int[] norm = normalizeCps((int[]) v[0], COMPAT | WIDTH | KANJI);
                    CORP_VARIANTS.add(new Object[] {norm, v[1], v[2]});
                }
            }
        }
        for (int c : "・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》".codePoints().toArray()) {
            SYMBOLS.add(c);
        }
        int[] hy = {0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63};
        for (int c : hy) {
            HYPHENS.add(c);
        }
        int[] sp = {0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000};
        for (int c : sp) {
            SPACES.add(c);
        }
        for (int c = 0x2000; c <= 0x200A; c++) {
            SPACES.add(c);
        }
    }

    private Nayose() {
    }

    // ------------------------------------------------------------ 部品

    private static int[] hexList(String s) {
        if (s.isEmpty()) {
            return new int[0];
        }
        String[] p = s.split(" ");
        int[] r = new int[p.length];
        for (int i = 0; i < p.length; i++) {
            r[i] = Integer.parseInt(p[i], 16);
        }
        return r;
    }

    /** 前後に 1 文字ずつ付ける（-1 なら付けない） */
    private static int[] wrap(int before, int[] mid, int after) {
        int n = mid.length + (before >= 0 ? 1 : 0) + (after >= 0 ? 1 : 0);
        int[] r = new int[n];
        int k = 0;
        if (before >= 0) {
            r[k++] = before;
        }
        for (int c : mid) {
            r[k++] = c;
        }
        if (after >= 0) {
            r[k++] = after;
        }
        return r;
    }

    private static final class IntBuf {
        int[] a = new int[16];
        int n;

        void add(int c) {
            if (n == a.length) {
                a = java.util.Arrays.copyOf(a, n * 2);
            }
            a[n++] = c;
        }

        void addAll(int[] cs) {
            for (int c : cs) {
                add(c);
            }
        }

        int[] toArray() {
            return java.util.Arrays.copyOf(a, n);
        }
    }

    private static String str(int[] cps) {
        return new String(cps, 0, cps.length);
    }

    private static void checkFlags(int flags) {
        if (flags < 0 || flags > 255) {
            throw new HikariKitNayoseException(NayoseErrorCodes.BAD_FLAGS, "flags は 0〜255");
        }
    }

    private static boolean isKana(int c) {
        return (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA)
                || (c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F);
    }

    private static boolean isKanji(int c) {
        return (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF)
                || (c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005;
    }

    // ------------------------------------------------------------ normalize_text

    private static int[] compat(int[] in) {
        IntBuf out = new IntBuf();
        for (int c : in) {
            int[] to = COMPAT_MAP.get(c);
            if (to != null) {
                out.addAll(to);
            } else {
                out.add(c);
            }
        }
        return out.toArray();
    }

    private static int[] width(int[] in) {
        IntBuf out = new IntBuf();
        for (int c : in) {
            Integer w = WIDE_MAP.get(c);
            if (w != null) {
                out.add(w);
                continue;
            }
            Integer m = NARROW_MAP.get(c);
            if (m == null) {
                out.add(c);
                continue;
            }
            if (c == 0xFF9E || c == 0xFF9F) {
                int mark = c == 0xFF9E ? 0x3099 : 0x309A;
                if (out.n > 0) {
                    Integer comp = COMPOSE_MAP.get(((long) out.a[out.n - 1] << 32) | mark);
                    if (comp != null) {
                        out.a[out.n - 1] = comp;
                        continue;
                    }
                }
            }
            out.add(m);
        }
        return out.toArray();
    }

    private static int[] kanji(int[] in) {
        int[] out = new int[in.length];
        for (int i = 0; i < in.length; i++) {
            Integer n = KANJI_MAP.get(in[i]);
            out[i] = n != null ? n : in[i];
        }
        return out;
    }

    private static int[] hyphen(int[] in) {
        IntBuf out = new IntBuf();
        for (int c : in) {
            if (HYPHENS.contains(c)) {
                out.add(out.n > 0 && isKana(out.a[out.n - 1]) ? 0x30FC : 0x2D);
            } else {
                out.add(c);
            }
        }
        return out.toArray();
    }

    private static int looseOne(int c) {
        boolean hira = (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E;
        if (hira) {
            c += 0x60;
        }
        Integer v = KANA_FIRST.get(c);
        if (v != null) {
            c = v;
        }
        v = KANA_SMALL.get(c);
        if (v != null) {
            c = v;
        }
        v = KANA_VOICE.get(c);
        if (v != null) {
            c = v;
        }
        if (hira) {
            c -= 0x60;
        }
        return c;
    }

    private static int[] loose(int[] in) {
        IntBuf out = new IntBuf();
        for (int c : in) {
            if (c == 0x30FC || (c >= 0x3099 && c <= 0x309C)) {
                continue;
            }
            out.add(looseOne(c));
        }
        return out.toArray();
    }

    private static int[] upper(int[] in) {
        int[] out = new int[in.length];
        for (int i = 0; i < in.length; i++) {
            int c = in[i];
            if ((c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A)) {
                c -= 0x20;
            }
            out[i] = c;
        }
        return out;
    }

    private static int[] remove(int[] in, Set<Integer> set) {
        IntBuf out = new IntBuf();
        for (int c : in) {
            if (!set.contains(c)) {
                out.add(c);
            }
        }
        return out.toArray();
    }

    private static int[] normalizeCps(int[] cps, int flags) {
        if ((flags & COMPAT) != 0) {
            cps = compat(cps);
        }
        if ((flags & WIDTH) != 0) {
            cps = width(cps);
        }
        if ((flags & KANJI) != 0) {
            cps = kanji(cps);
        }
        if ((flags & HYPHEN) != 0) {
            cps = hyphen(cps);
        }
        if ((flags & KANA_LOOSE) != 0) {
            cps = loose(cps);
        }
        if ((flags & SYMBOL) != 0) {
            cps = remove(cps, SYMBOLS);
        }
        if ((flags & SPACE) != 0) {
            cps = remove(cps, SPACES);
        }
        if ((flags & CASE) != 0) {
            cps = upper(cps);
        }
        return cps;
    }

    /**
     * 汎用のそろえ。順番は COMPAT → WIDTH → KANJI → HYPHEN → KANA_LOOSE → SYMBOL → SPACE → CASE。
     *
     * @throws HikariKitNayoseException flags が 0〜255 でないとき
     */
    public static String normalizeText(String s, int flags) {
        try {
            return implNormalizeText(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_TEXT, new Object[] {s, flags});
        }
    }

    private static String implNormalizeText(String s, int flags) {
        checkFlags(flags);
        return str(normalizeCps(s.codePoints().toArray(), flags));
    }

    /** 旧字体・異体字を標準の字に置き換えるだけ */
    public static String standardKanji(String s) {
        return str(kanji(s.codePoints().toArray()));
    }

    private static int[] trim(int[] in) {
        int a = 0;
        int b = in.length;
        while (a < b && SPACES.contains(in[a])) {
            a++;
        }
        while (b > a && SPACES.contains(in[b - 1])) {
            b--;
        }
        return java.util.Arrays.copyOfRange(in, a, b);
    }

    // ------------------------------------------------------------ 会社・法人

    private static boolean startsWith(int[] s, int[] p) {
        if (p.length > s.length) {
            return false;
        }
        for (int i = 0; i < p.length; i++) {
            if (s[i] != p[i]) {
                return false;
            }
        }
        return true;
    }

    private static boolean endsWith(int[] s, int[] p) {
        if (p.length > s.length) {
            return false;
        }
        int off = s.length - p.length;
        for (int i = 0; i < p.length; i++) {
            if (s[off + i] != p[i]) {
                return false;
            }
        }
        return true;
    }

    /** 法人格の種類・位置・本体を返す。本体は COMPAT・WIDTH・KANJI をかけ、前後の空白を取り除いた形。 */
    public static CompanyParts companyParts(String s) {
        int[] d = trim(normalizeCps(s.codePoints().toArray(), COMPAT | WIDTH | KANJI));
        int bestLen = -1;
        int bestId = 0;
        for (Object[] v : CORP_VARIANTS) {
            int[] text = (int[]) v[0];
            char pos = (Character) v[2];
            if ((pos == 'A' || pos == 'F') && startsWith(d, text)) {
                int id = (Integer) v[1];
                if (text.length > bestLen || (text.length == bestLen && id < bestId)) {
                    bestLen = text.length;
                    bestId = id;
                }
            }
        }
        if (bestLen >= 0) {
            return new CompanyParts(bestId, CompanyParts.POSITION_FRONT,
                    str(trim(java.util.Arrays.copyOfRange(d, bestLen, d.length))));
        }
        for (Object[] v : CORP_VARIANTS) {
            int[] text = (int[]) v[0];
            char pos = (Character) v[2];
            if ((pos == 'A' || pos == 'B') && endsWith(d, text)) {
                int id = (Integer) v[1];
                if (text.length > bestLen || (text.length == bestLen && id < bestId)) {
                    bestLen = text.length;
                    bestId = id;
                }
            }
        }
        if (bestLen >= 0) {
            return new CompanyParts(bestId, CompanyParts.POSITION_BACK,
                    str(trim(java.util.Arrays.copyOfRange(d, 0, d.length - bestLen))));
        }
        return new CompanyParts(0, CompanyParts.POSITION_NONE, str(d));
    }

    /**
     * 会社・法人名のそろえ。corp_mode が 1・2 のときは、法人格の検出のために先に COMPAT・WIDTH・KANJI をかける
     * （flags に含まれていなくても本体に反映される）。
     *
     * @param corpMode 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）
     * @throws HikariKitNayoseException flags・corpMode が範囲外のとき
     */
    public static String normalizeCompany(String s, int flags, int corpMode) {
        try {
            return implNormalizeCompany(s, flags, corpMode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_COMPANY, new Object[] {s, flags, corpMode});
        }
    }

    private static String implNormalizeCompany(String s, int flags, int corpMode) {
        checkFlags(flags);
        if (corpMode < 0 || corpMode > 2) {
            throw new HikariKitNayoseException(ComErrorCodes.BAD_ENUM, "corp_mode は 0〜2");
        }
        if (corpMode == CORP_KEEP) {
            return normalizeText(s, flags);
        }
        CompanyParts p = companyParts(s);
        String body = p.getBody();
        if (corpMode == CORP_UNIFY && p.getType() != 0) {
            String formal = str(CORP_FORMAL.get(p.getType()));
            body = p.getPosition() == CompanyParts.POSITION_FRONT ? formal + body : body + formal;
        }
        return normalizeText(body, flags);
    }

    // ------------------------------------------------------------ 個人・カナ・住所

    /** 個人の氏名のそろえ。前後の空白を取り除いてから {@link #normalizeText(String, int)}。 */
    public static String normalizePerson(String s, int flags) {
        try {
            return implNormalizePerson(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_PERSON, new Object[] {s, flags});
        }
    }

    private static String implNormalizePerson(String s, int flags) {
        checkFlags(flags);
        return str(normalizeCps(trim(s.codePoints().toArray()), flags));
    }

    /** 読みのカナのそろえ。ひらがな→カタカナを行い、WIDTH を必ず付けて {@link #normalizeText(String, int)}。 */
    public static String normalizeKana(String s, int flags) {
        try {
            return implNormalizeKana(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_KANA, new Object[] {s, flags});
        }
    }

    private static String implNormalizeKana(String s, int flags) {
        checkFlags(flags);
        int[] cps = s.codePoints().toArray();
        for (int i = 0; i < cps.length; i++) {
            int c = cps[i];
            if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E) {
                cps[i] = c + 0x60;
            }
        }
        return str(normalizeCps(cps, flags | WIDTH));
    }

    private static final String KNUM = "〇一二三四五六七八九十百千";

    private static boolean isKNum(int c) {
        return c < 0x10000 && KNUM.indexOf(c) >= 0;
    }

    private static boolean isDigit(int c) {
        return c >= '0' && c <= '9';
    }

    private static boolean has(int[] t, int i, String lit) {
        if (i + lit.length() > t.length) {
            return false;
        }
        for (int k = 0; k < lit.length(); k++) {
            if (t[i + k] != lit.charAt(k)) {
                return false;
            }
        }
        return true;
    }

    private static int kdigit(int c) {
        return "〇一二三四五六七八九".indexOf(c);
    }

    private static int kunit(int c) {
        return c == '十' ? 10 : c == '百' ? 100 : c == '千' ? 1000 : 0;
    }

    /** 漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ null。 */
    private static String kanjiNumber(int[] t, int from, int to) {
        boolean pos = false;
        for (int i = from; i < to; i++) {
            if (kunit(t[i]) != 0) {
                pos = true;
            }
        }
        if (!pos) {
            StringBuilder sb = new StringBuilder();
            for (int i = from; i < to; i++) {
                sb.append(kdigit(t[i]));
            }
            return sb.toString();
        }
        int total = 0;
        int cur = -1;
        int last = 10000;
        for (int i = from; i < to; i++) {
            int c = t[i];
            int u = kunit(c);
            if (u == 0) {
                if (cur != -1) {
                    return null;
                }
                cur = kdigit(c);
            } else {
                if (u >= last) {
                    return null;
                }
                total += (cur == -1 ? 1 : cur) * u;
                cur = -1;
                last = u;
            }
        }
        if (cur != -1) {
            total += cur;
        }
        return Integer.toString(total);
    }

    private static boolean afterHyphen(IntBuf out) {
        int k = out.n;
        while (k > 0 && isDigit(out.a[k - 1])) {
            k--;
        }
        return k > 0 && out.a[k - 1] == '-';
    }

    private static boolean isNoChar(int c) {
        return c == 'の' || c == 'ノ' || c == '之';
    }

    private static int[] addressRules(int[] t) {
        // 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
        IntBuf out = new IntBuf();
        int i = 0;
        while (i < t.length) {
            if (isKNum(t[i])) {
                int j = i;
                while (j < t.length && isKNum(t[j])) {
                    j++;
                }
                String conv = null;
                int n = out.n;
                boolean afterNo = n >= 2 && isNoChar(out.a[n - 1])
                        && (out.a[n - 2] == '番'
                        || (n >= 3 && out.a[n - 3] == '丁' && out.a[n - 2] == '目')
                        || (n >= 3 && out.a[n - 3] == '番' && out.a[n - 2] == '地'));
                if (afterNo) {
                    conv = kanjiNumber(t, i, j);
                } else if (has(t, j, "丁目") || has(t, j, "番地") || has(t, j, "号") || has(t, j, "階")) {
                    conv = kanjiNumber(t, i, j);
                } else if (has(t, j, "番") && !(j - i == 1 && t[i] == '十')) {
                    if (j + 1 < t.length && (isDigit(t[j + 1]) || isKNum(t[j + 1]))) {
                        conv = kanjiNumber(t, i, j);
                    }
                }
                if (conv != null) {
                    for (int k = 0; k < conv.length(); k++) {
                        out.add(conv.charAt(k));
                    }
                } else {
                    for (int k = i; k < j; k++) {
                        out.add(t[k]);
                    }
                }
                i = j;
            } else {
                out.add(t[i]);
                i++;
            }
        }
        t = out.toArray();
        // 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
        out = new IntBuf();
        i = 0;
        while (i < t.length) {
            int c = t[i];
            if (i > 0 && isDigit(t[i - 1])) {
                String unit = null;
                if (has(t, i, "丁目")) {
                    unit = "丁目";
                } else if (has(t, i, "番地")) {
                    unit = "番地";
                } else if (has(t, i, "番")) {
                    unit = "番";
                }
                if (unit != null) {
                    int k = i + unit.length();
                    if (k < t.length && isDigit(t[k])) {
                        out.add('-');
                        i = k;
                        continue;
                    }
                    if (k + 1 < t.length && isNoChar(t[k]) && isDigit(t[k + 1])) {
                        out.add('-');
                        i = k + 1;
                        continue;
                    }
                }
                if (isNoChar(c) && i + 1 < t.length && isDigit(t[i + 1])) {
                    out.add('-');
                    i++;
                    continue;
                }
                if (c == '号' && (i + 1 == t.length || (t[i + 1] != '室' && afterHyphen(out)))) {
                    i++;
                    continue;
                }
            }
            out.add(c);
            i++;
        }
        t = out.toArray();
        // 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
        out = new IntBuf();
        for (i = 0; i < t.length; i++) {
            int c = t[i];
            boolean prevK = i > 0 && isKanji(t[i - 1]);
            boolean nextK = i + 1 < t.length && isKanji(t[i + 1]);
            if (c == 'ヶ' || c == 'ゖ') {
                out.add('ケ');
            } else if (c == 'が' && prevK && nextK) {
                out.add('ケ');
            } else if (isNoChar(c) && prevK && nextK) {
                out.add('ノ');
            } else {
                out.add(c);
            }
        }
        return out.toArray();
    }

    /** 住所のそろえ。COMPAT・WIDTH・HYPHEN を必ず付けて normalizeText し、漢数字・丁目番地号・ヶ・ノ をそろえる。 */
    public static String normalizeAddress(String s, int flags) {
        try {
            return implNormalizeAddress(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NayoseErrorCodes.LOOK_NAYOSE_NORMALIZE_ADDRESS, new Object[] {s, flags});
        }
    }

    private static String implNormalizeAddress(String s, int flags) {
        checkFlags(flags);
        return str(addressRules(normalizeCps(s.codePoints().toArray(), flags | WIDTH | COMPAT | HYPHEN)));
    }
}
