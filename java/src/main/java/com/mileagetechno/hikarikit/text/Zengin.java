package com.mileagetechno.hikarikit.text;

import com.mileagetechno.hikarikit.ComErrorDetail;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * 全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナへの変換。
 *
 * <p>使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
 * 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
 * {@code ext} を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。</p>
 *
 * <ul>
 * <li>全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。</li>
 * <li>小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。</li>
 * <li>長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .</li>
 * <li>それ以外の文字（漢字・、 。 , & など）は {@link HikariKitTextException}。位置は getIndex() で分かる。</li>
 * </ul>
 */
public final class Zengin {

    private static final String SMALL_FULL = "ァィゥェォッャュョヮヵヶヰヱ";
    private static final String LARGE_FULL = "アイウエオツヤユヨワカケイエ";
    private static final String SMALL_HALF = "ｧｨｩｪｫｯｬｭｮ";
    private static final String LARGE_HALF = "ｱｲｳｴｵﾂﾔﾕﾖ";
    private static final String DASHES = "ーｰ-‐‑–—―−";

    private Zengin() {
    }

    /** 全銀フォーマット用の半角カナにする */
    public static String toZengin(String s, boolean ext) {
        try {
            return implToZengin(s, ext);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN, new Object[] {s, ext});
        }
    }

    private static String implToZengin(String s, boolean ext) {
        return convert(s, ext, 0);
    }

    /** 全銀フォーマット用の半角カナにし、JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す */
    public static byte[] toZenginBytes(String s, boolean ext) {
        try {
            return implToZenginBytes(s, ext);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_TO_ZENGIN_BYTES, new Object[] {s, ext});
        }
    }

    private static byte[] implToZenginBytes(String s, boolean ext) {
        String z = toZengin(s, ext);
        byte[] b = new byte[z.length()];
        for (int i = 0; i < z.length(); i++) {
            char c = z.charAt(i);
            b[i] = (byte) (c < 0x80 ? c : c - 0xFF61 + 0xA1);
        }
        return b;
    }

    static String convert(String s, boolean ext, int offset) {
        StringBuilder sb = new StringBuilder(s.length());
        int idx = 0;
        for (int i = 0; i < s.length(); idx++) {
            int c = s.codePointAt(i);
            i += Character.charCount(c);
            if (c >= 0xFF01 && c <= 0xFF5E) {
                c -= 0xFEE0;
            } else if (c == 0x3000) {
                c = ' ';
            }
            if (c >= 'a' && c <= 'z') {
                c -= 0x20;
            }
            if (c < 0x10000) {
                c = Kana.hiraToKata((char) c);
            }
            if (DASHES.indexOf(c) >= 0) {
                sb.append('-');
                continue;
            }
            if (c == 0x30FB || c == 0xFF65) {
                sb.append('.');
                continue;
            }
            if (c == '\\' || c == 0xA5 || c == 0xFFE5) {
                if (!ext) {
                    throw invalid(offset + idx, c);
                }
                sb.append('\\');
                continue;
            }
            if (c == 0x300C) {
                c = 0xFF62;
            } else if (c == 0x300D) {
                c = 0xFF63;
            }
            // 全角カナ: 大きい字にしてから半角へ
            String seq;
            if (c == 0x30F8) {
                seq = "ｲﾞ"; // ヸ → ｲﾞ
            } else if (c == 0x30F9) {
                seq = "ｴﾞ"; // ヹ → ｴﾞ
            } else {
                int k = c < 0x10000 ? SMALL_FULL.indexOf(c) : -1;
                if (k >= 0) {
                    c = LARGE_FULL.charAt(k);
                }
                String h = c < 0x10000 ? Kana.halfKana(c) : null;
                seq = h != null ? h : new String(Character.toChars(c));
            }
            for (int j = 0; j < seq.length(); j++) {
                char x = seq.charAt(j);
                int k = SMALL_HALF.indexOf(x);
                if (k >= 0) {
                    x = LARGE_HALF.charAt(k);
                }
                if (!allowed(x, ext)) {
                    throw invalid(offset + idx, c);
                }
                sb.append(x);
            }
        }
        return sb.toString();
    }

    private static boolean allowed(char x, boolean ext) {
        if ((x >= '0' && x <= '9') || (x >= 'A' && x <= 'Z')) {
            return true;
        }
        if (x == ' ' || x == '(' || x == ')' || x == '-' || x == '.') {
            return true;
        }
        if (x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70) {
            return true; // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
        }
        return ext && (x == '\\' || x == '/' || x == 0xFF62 || x == 0xFF63);
    }

    private static HikariKitTextException invalid(int index, int c) {
        return new HikariKitTextException(index,
                "全銀フォーマットで使えない文字です: 位置 " + index + " 「" + new String(Character.toChars(c)) + "」",
                TextErrorCodes.CHAR_NOT_ZENGIN);
    }

    // ---- 口座名義の略語 --------------------------------------------------

    /** 略語の種類 */
    public enum Category {
        /** 法人略語（株式会社 → ｶ など）。かっこを付ける */
        CORP,
        /** 営業所略語（営業所 → ｴｲ など）。かっこを付ける */
        OFFICE,
        /** 事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない */
        BUSINESS
    }

    /** 略語表の 1 行 */
    public static final class Abbreviation {
        private final Category category;
        private final String name;
        private final String kana;

        Abbreviation(Category category, String name, String kana) {
            this.category = category;
            this.name = name;
            this.kana = kana;
        }

        public Category category() {
            return category;
        }

        /** 正式名称（漢字） */
        public String name() {
            return name;
        }

        /** 略語（半角カナ） */
        public String kana() {
            return kana;
        }
    }

    private static final String[][] TABLE = {
        {"C", "株式会社", "カ"}, {"C", "有限会社", "ユ"}, {"C", "合名会社", "メ"}, {"C", "合資会社", "シ"},
        {"C", "合同会社", "ド"}, {"C", "医療法人", "イ"}, {"C", "医療法人社団", "イ"}, {"C", "医療法人財団", "イ"},
        {"C", "社会医療法人", "イ"}, {"C", "財団法人", "ザイ"}, {"C", "一般財団法人", "ザイ"},
        {"C", "公益財団法人", "ザイ"}, {"C", "社団法人", "シヤ"}, {"C", "一般社団法人", "シヤ"},
        {"C", "公益社団法人", "シヤ"}, {"C", "宗教法人", "シユウ"}, {"C", "学校法人", "ガク"},
        {"C", "社会福祉法人", "フク"}, {"C", "更生保護法人", "ホゴ"}, {"C", "相互会社", "ソ"},
        {"C", "特定非営利活動法人", "トクヒ"}, {"C", "独立行政法人", "ドク"}, {"C", "地方独立行政法人", "チドク"},
        {"C", "中期目標管理法人", "モク"}, {"C", "国立研究開発法人", "ケン"}, {"C", "行政執行法人", "シツ"},
        {"C", "弁護士法人", "ベン"}, {"C", "有限責任中間法人", "チユウ"}, {"C", "無限責任中間法人", "チユウ"},
        {"C", "行政書士法人", "ギヨ"}, {"C", "司法書士法人", "シホウ"}, {"C", "税理士法人", "ゼイ"},
        {"C", "国立大学法人", "ダイ"}, {"C", "公立大学法人", "ダイ"}, {"C", "農事組合法人", "ノウ"},
        {"C", "管理組合法人", "カンリ"}, {"C", "社会保険労務士法人", "ロウム"},
        {"O", "営業所", "エイ"}, {"O", "出張所", "シユツ"},
        {"B", "連合会", "レン"}, {"B", "共済組合", "キヨウサイ"}, {"B", "協同組合", "キヨウクミ"},
        {"B", "生命保険", "セイメイ"}, {"B", "海上火災保険", "カイジヨウ"}, {"B", "火災海上保険", "カサイ"},
        {"B", "健康保険組合", "ケンポ"}, {"B", "国民健康保険組合", "コクホ"},
        {"B", "国民健康保険団体連合会", "コクホレン"}, {"B", "社会保険診療報酬支払基金", "シヤホ"},
        {"B", "厚生年金基金", "コウネン"}, {"B", "従業員組合", "ジユウクミ"}, {"B", "労働組合", "ロウクミ"},
        {"B", "生活協同組合", "セイキヨウ"}, {"B", "食糧販売協同組合", "シヨクハンキヨウ"},
        {"B", "国家公務員共済組合連合会", "コクキヨウレン"}, {"B", "農業協同組合連合会", "ノウキヨウレン"},
        {"B", "経済農業協同組合連合会", "ケイザイレン"}, {"B", "共済農業協同組合連合会", "キヨウサイレン"},
        {"B", "漁業協同組合", "ギヨキヨウ"}, {"B", "漁業協同組合連合会", "ギヨレン"},
        {"B", "公共職業安定所", "シヨクアン"}, {"B", "社会福祉協議会", "シヤキヨウ"},
        {"B", "特別養護老人ホーム", "トクヨウ"}, {"B", "有限責任事業組合", "ユウクミ"},
    };

    private static final List<Abbreviation> ABBREVIATIONS;
    /** 長い名称から順に（「医療法人社団」を「医療法人」より先に見る） */
    private static final List<Abbreviation> BY_LENGTH;

    static {
        List<Abbreviation> list = new ArrayList<>();
        for (String[] r : TABLE) {
            Category cat = r[0].equals("C") ? Category.CORP : r[0].equals("O") ? Category.OFFICE : Category.BUSINESS;
            list.add(new Abbreviation(cat, r[1], convert(r[2], false, 0)));
        }
        ABBREVIATIONS = java.util.Collections.unmodifiableList(list);
        List<Abbreviation> sorted = new ArrayList<>(list);
        sorted.sort(Comparator.comparingInt((Abbreviation a) -> -a.name().length()));
        BY_LENGTH = sorted;
    }

    /** 略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語） */
    public static List<Abbreviation> abbreviations() {
        return ABBREVIATIONS;
    }

    /** 正式名称（漢字）から略語を探す。無ければ null */
    public static Abbreviation findAbbreviation(String name) {
        for (Abbreviation a : ABBREVIATIONS) {
            if (a.name().equals(name)) {
                return a;
            }
        }
        return null;
    }

    private static boolean isSpace(int c) {
        return c == ' ' || c == 0x3000;
    }

    /**
     * 口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、残りは全銀カナにする。
     * <pre>
     * 株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
     * ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
     * </pre>
     * 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
     * 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら {@link HikariKitTextException}。
     * 漢字の名称（商事 など）が残っていても {@link HikariKitTextException}（名称部分はカナで渡す）。
     */
    public static String accountName(String s, boolean ext) {
        try {
            return implAccountName(s, ext);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextErrorCodes.LOOK_ZENGIN_ACCOUNT_NAME, new Object[] {s, ext});
        }
    }

    private static String implAccountName(String s, boolean ext) {
        int[] cps = s.codePoints().toArray();
        int start = 0;
        int end = cps.length;
        while (start < end && isSpace(cps[start])) {
            start++;
        }
        while (end > start && isSpace(cps[end - 1])) {
            end--;
        }
        StringBuilder out = new StringBuilder();
        Set<Category> used = new HashSet<>();
        int bufStart = start;
        boolean afterAbbrev = false;
        int i = start;
        while (i < end) {
            Abbreviation hit = null;
            for (Abbreviation a : BY_LENGTH) {
                if (matches(cps, i, end, a.name())) {
                    hit = a;
                    break;
                }
            }
            if (hit == null) {
                i++;
                continue;
            }
            if (!used.add(hit.category())) {
                throw new HikariKitTextException(i, "同じ種類の略語が 2 回あります: 位置 " + i + " 「" + hit.name() + "」",
                        TextErrorCodes.DUPLICATE_ABBREVIATION);
            }
            appendText(out, cps, bufStart, i, afterAbbrev, true, ext);
            int len = hit.name().codePointCount(0, hit.name().length());
            boolean head = i == start;
            boolean tail = i + len == end;
            if (hit.category() == Category.BUSINESS) {
                out.append(hit.kana());
            } else if (head) {
                out.append(hit.kana()).append(')');
            } else if (tail) {
                out.append('(').append(hit.kana());
            } else {
                out.append('(').append(hit.kana()).append(')');
            }
            i += len;
            bufStart = i;
            afterAbbrev = true;
        }
        appendText(out, cps, bufStart, end, afterAbbrev, false, ext);
        return out.toString();
    }

    private static boolean matches(int[] cps, int at, int end, String word) {
        int[] w = word.codePoints().toArray();
        if (at + w.length > end) {
            return false;
        }
        return Arrays.equals(Arrays.copyOfRange(cps, at, at + w.length), w);
    }

    /** cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす */
    private static void appendText(StringBuilder out, int[] cps, int from, int to,
                                   boolean afterAbbrev, boolean beforeAbbrev, boolean ext) {
        if (afterAbbrev) {
            while (from < to && isSpace(cps[from])) {
                from++;
            }
        }
        if (beforeAbbrev) {
            while (to > from && isSpace(cps[to - 1])) {
                to--;
            }
        }
        out.append(convert(new String(cps, from, to - from), ext, from));
    }
}
