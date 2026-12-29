package com.mileagetechno.hikarikit.textcheck;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.encoding.Cp932;

/**
 * 文字の検査（docs/text-check.md）。文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。
 * 言語の文字クラス・地域設定・浮動小数点は使わない。{@code is*} は空の文字列なら false。位置を返す関数は、無ければ -1。
 * flags は足し合わせる整数（決めたビット以外は !INVALID）。CP932 の表は {@code encoding} を使う。
 */
public final class Kind {
    private Kind() {
    }

    private static final int SPACE_FULL = 0x3000;
    private static final int SPACE_HALF = 0x20;

    // ---------------------------------------------------------------- 文字の集まり
    /** ァ〜ヺ・ー・ヽ・ヾ（中黒 U+30FB は含めない）。 */
    private static boolean zkana(int o) {
        return (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE);
    }

    /** ｦ〜ﾟ（ｰ ﾞ ﾟ を含む）。 */
    private static boolean hkana(int o) {
        return o >= 0xFF66 && o <= 0xFF9F;
    }

    /** ぁ〜ゖ・ゝ・ゞ・ー。 */
    private static boolean hira(int o) {
        return (o >= 0x3041 && o <= 0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC;
    }

    private static void flagsOk(int flags, int mx) {
        if (flags < 0 || flags > mx) {
            throw HikariKitError.invalidMsg("flags が不正です", TextCheckErrorCodes.BAD_FLAGS);
        }
    }

    private static boolean alnumCh(int o, int width, boolean letters) {
        boolean half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)));
        boolean full = (o >= 0xFF10 && o <= 0xFF19)
                || (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)));
        if (width == 0) {
            return half;
        }
        if (width == 1) {
            return full;
        }
        return half || full;
    }

    /** CP932 の 2 バイトのコード（無い・1 バイト文字は -1）。 */
    private static int code(int cp) {
        byte[] b = Cp932.encodeChar(cp);
        if (b == null || b.length != 2) {
            return -1;
        }
        return ((b[0] & 0xFF) << 8) | (b[1] & 0xFF);
    }

    private static int level(int o) {
        if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) {
            return 0;
        }
        int code = code(o);
        if (code < 0) {
            return -1;
        }
        int lead = code >> 8;
        int trail = code & 0xFF;
        int row = (lead - (lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + (trail >= 0x9F ? 1 : 0);
        if (row <= 8) { // 2 バイトの先頭は 0x81 以上なので row は 1 以上
            return 1;
        }
        if (row >= 16 && row <= 47) {
            return 2;
        }
        if (row >= 48 && row <= 84) {
            return 3;
        }
        return 4;
    }

    private static boolean invisible(int o) {
        return o == 0xAD || o == 0x061C || o == 0x180E || o == 0xFEFF || (o >= 0x200B && o <= 0x200F)
                || (o >= 0x202A && o <= 0x202E) || (o >= 0x2060 && o <= 0x2064) || (o >= 0x2066 && o <= 0x206F);
    }

    /** find_control・remove_control が数える種類の文字か。 */
    static boolean isCtl(int o, int flags) {
        if ((flags & 1) != 0 && ((o <= 0x1F && o != 9 && o != 10 && o != 13) || o == 0x7F || (o >= 0x80 && o <= 0x9F))) {
            return true;
        }
        if ((flags & 2) != 0 && (o == 9 || o == 10 || o == 13)) {
            return true;
        }
        if ((flags & 4) != 0 && invisible(o)) {
            return true;
        }
        return (flags & 8) != 0 && ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD));
    }

    private static int[] cps(String s) {
        return s.codePoints().toArray();
    }

    private static boolean isDigit(char c) {
        return c >= '0' && c <= '9';
    }

    /** 半角数字 7 桁（ハイフンを除いたもの）。形が違えば null。 */
    private static String postalDigits(String s, int style) {
        if (style < 0 || style > 2) {
            throw HikariKitError.invalidMsg("形の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        String d;
        if (s.length() == 8 && s.charAt(3) == '-' && (style == 0 || style == 2)) {
            d = s.substring(0, 3) + s.substring(4);
        } else if (s.length() == 7 && (style == 1 || style == 2)) {
            d = s;
        } else {
            return null;
        }
        for (int i = 0; i < d.length(); i++) {
            if (!isDigit(d.charAt(i))) {
                return null;
            }
        }
        return d;
    }

    private static boolean atext(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
                || "!#$%&'*+-/=?^_`{|}~".indexOf(c) >= 0;
    }

    private static boolean labelCh(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-';
    }

    // ---------------------------------------------------------------- 文字の種類
    /** 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。 */
    public static boolean isZenkakuKana(String s, int flags) {
        try {
            return implIsZenkakuKana(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_ZENKAKU_KANA, new Object[] {s, flags});
        }
    }

    private static boolean implIsZenkakuKana(String s, int flags) {
        flagsOk(flags, 3);
        if (s.isEmpty()) {
            return false;
        }
        for (int o : cps(s)) {
            if (zkana(o)) {
                continue;
            }
            if ((flags & 1) != 0 && (o == SPACE_FULL || o == SPACE_HALF)) {
                continue;
            }
            if ((flags & 2) != 0 && o == 0x30FB) {
                continue;
            }
            return false;
        }
        return true;
    }

    /** 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。 */
    public static boolean isHankakuKana(String s, int flags) {
        try {
            return implIsHankakuKana(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_HANKAKU_KANA, new Object[] {s, flags});
        }
    }

    private static boolean implIsHankakuKana(String s, int flags) {
        flagsOk(flags, 7);
        if (s.isEmpty()) {
            return false;
        }
        for (int o : cps(s)) {
            if (hkana(o)) {
                continue;
            }
            if ((flags & 1) != 0 && o == SPACE_HALF) {
                continue;
            }
            if ((flags & 2) != 0 && o == 0xFF65) {
                continue;
            }
            if ((flags & 4) != 0 && o >= 0xFF61 && o <= 0xFF64) {
                continue;
            }
            return false;
        }
        return true;
    }

    /** 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。 */
    public static boolean isHiragana(String s, int flags) {
        try {
            return implIsHiragana(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_HIRAGANA, new Object[] {s, flags});
        }
    }

    private static boolean implIsHiragana(String s, int flags) {
        flagsOk(flags, 3);
        if (s.isEmpty()) {
            return false;
        }
        for (int o : cps(s)) {
            if (hira(o)) {
                continue;
            }
            if ((flags & 1) != 0 && (o == SPACE_FULL || o == SPACE_HALF)) {
                continue;
            }
            if ((flags & 2) != 0 && o == 0x30FB) {
                continue;
            }
            return false;
        }
        return true;
    }

    private static boolean allWidth(String s, int width, boolean letters) {
        if (width < 0 || width > 2) {
            throw HikariKitError.invalidMsg("幅の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        if (s.isEmpty()) {
            return false;
        }
        for (int o : cps(s)) {
            if (!alnumCh(o, width, letters)) {
                return false;
            }
        }
        return true;
    }

    /** 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。 */
    public static boolean isAlnum(String s, int width) {
        try {
            return implIsAlnum(s, width);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_ALNUM, new Object[] {s, width});
        }
    }

    private static boolean implIsAlnum(String s, int width) {
        return allWidth(s, width, true);
    }

    /** 数字だけ。width は {@link #isAlnum} と同じ。 */
    public static boolean isDigits(String s, int width) {
        try {
            return implIsDigits(s, width);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_DIGITS, new Object[] {s, width});
        }
    }

    private static boolean implIsDigits(String s, int width) {
        return allWidth(s, width, false);
    }

    /** 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。 */
    public static long findPlatformDependent(String s) {
        int[] c = cps(s);
        for (int i = 0; i < c.length; i++) {
            int code = code(c[i]);
            if (code >= 0) {
                int lead = code >> 8;
                if (lead == 0x87 || lead == 0xFA || lead == 0xFB || lead == 0xFC) {
                    return i;
                }
            }
        }
        return -1;
    }

    /**
     * 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・
     * -1 CP932 に無い。1 文字でなければ !INVALID。
     */
    public static int jisLevel(String ch) {
        try {
            return implJisLevel(ch);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_JIS_LEVEL, new Object[] {ch});
        }
    }

    private static int implJisLevel(String ch) {
        if (ch.codePointCount(0, ch.length()) != 1) {
            throw HikariKitError.invalidMsg("1 文字ではありません", TextCheckErrorCodes.NOT_ONE_CHAR);
        }
        return level(ch.codePointAt(0));
    }

    /**
     * 全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。
     * singleByte が true なら半角（ASCII・半角カナ）も許す。
     */
    public static boolean isJisX0208(String s, int maxLevel, boolean singleByte) {
        try {
            return implIsJisX0208(s, maxLevel, singleByte);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_JIS_X0208, new Object[] {s, maxLevel, singleByte});
        }
    }

    private static boolean implIsJisX0208(String s, int maxLevel, boolean singleByte) {
        if (maxLevel != 1 && maxLevel != 2) {
            throw HikariKitError.invalidMsg("水準が不正です", TextCheckErrorCodes.BAD_LEVEL);
        }
        if (s.isEmpty()) {
            return false;
        }
        for (int o : cps(s)) {
            int lv = level(o);
            if (lv == 0) {
                if (!singleByte) {
                    return false;
                }
            } else if (lv == 1 || lv == 2) {
                continue;
            } else if (lv == 3) {
                if (maxLevel < 2) {
                    return false;
                }
            } else {
                return false;
            }
        }
        return true;
    }

    /** U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。 */
    public static long findNonbmp(String s) {
        int[] c = cps(s);
        for (int i = 0; i < c.length; i++) {
            if (c[i] >= 0x10000) {
                return i;
            }
        }
        return -1;
    }

    /** U+10000 以上の字の数。 */
    public static long countNonbmp(String s) {
        long n = 0;
        for (int o : cps(s)) {
            if (o >= 0x10000) {
                n++;
            }
        }
        return n;
    }

    /** flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。 */
    public static long findControl(String s, int flags) {
        try {
            return implFindControl(s, flags);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_FIND_CONTROL, new Object[] {s, flags});
        }
    }

    private static long implFindControl(String s, int flags) {
        flagsOk(flags, 15);
        int[] c = cps(s);
        for (int i = 0; i < c.length; i++) {
            if (isCtl(c[i], flags)) {
                return i;
            }
        }
        return -1;
    }

    /** 半角数字 3 桁＋4 桁。style 0 {@code 123-4567}・1 {@code 1234567}・2 どちらでも。実在は調べない。 */
    public static boolean isPostalCode(String s, int style) {
        try {
            return implIsPostalCode(s, style);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_POSTAL_CODE, new Object[] {s, style});
        }
    }

    private static boolean implIsPostalCode(String s, int style) {
        return postalDigits(s, style) != null;
    }

    /** どちらの形も受けて、hyphen が true なら {@code 123-4567}、false なら {@code 1234567}。形が違えば !INVALID。 */
    public static String formatPostalCode(String s, boolean hyphen) {
        try {
            return implFormatPostalCode(s, hyphen);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_FORMAT_POSTAL_CODE, new Object[] {s, hyphen});
        }
    }

    private static String implFormatPostalCode(String s, boolean hyphen) {
        String d = postalDigits(s, 2);
        if (d == null) {
            throw HikariKitError.invalidMsg("郵便番号の形ではありません", TextCheckErrorCodes.BAD_POSTAL_FORMAT);
        }
        return hyphen ? d.substring(0, 3) + "-" + d.substring(3) : d;
    }

    /** 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す。 */
    public static boolean isEmail(String s, boolean legacy) {
        int at = s.indexOf('@');
        if (at < 0 || s.indexOf('@', at + 1) >= 0 || s.length() > 254) {
            return false;
        }
        String local = s.substring(0, at);
        String domain = s.substring(at + 1);
        if (local.length() < 1 || local.length() > 64 || domain.length() < 1 || domain.length() > 253) {
            return false;
        }
        for (int i = 0; i < local.length(); i++) {
            char c = local.charAt(i);
            if (c != '.' && !atext(c)) {
                return false;
            }
        }
        if (!legacy && (local.charAt(0) == '.' || local.charAt(local.length() - 1) == '.' || local.contains(".."))) {
            return false;
        }
        String[] labels = domain.split("\\.", -1);
        if (labels.length < 2) {
            return false;
        }
        for (String lb : labels) {
            if (lb.length() < 1 || lb.length() > 63 || lb.charAt(0) == '-' || lb.charAt(lb.length() - 1) == '-') {
                return false;
            }
            for (int i = 0; i < lb.length(); i++) {
                if (!labelCh(lb.charAt(i))) {
                    return false;
                }
            }
        }
        String last = labels[labels.length - 1];
        for (int i = 0; i < last.length(); i++) {
            if (!isDigit(last.charAt(i))) {
                return true;
            }
        }
        return false;
    }

    private static boolean kanaOk(int kind, int o) {
        return kind == 0 ? zkana(o) : kind == 1 ? hkana(o) : hira(o);
    }

    private static boolean part(int[] c, int from, int to, int kind) {
        if (from >= to) {
            return false;
        }
        for (int i = from; i < to; i++) {
            if (!kanaOk(kind, c[i])) {
                return false;
            }
        }
        return true;
    }

    /**
     * カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・
     * 2 どちらでも。
     */
    public static boolean isKanaName(String s, int kind, int sep) {
        try {
            return implIsKanaName(s, kind, sep);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, TextCheckErrorCodes.LOOK_KIND_IS_KANA_NAME, new Object[] {s, kind, sep});
        }
    }

    private static boolean implIsKanaName(String s, int kind, int sep) {
        if (kind < 0 || kind > 2 || sep < 0 || sep > 2) {
            throw HikariKitError.invalidMsg("種類・区切りの番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        int[] c = cps(s);
        int count = 0;
        int idx = -1;
        for (int i = 0; i < c.length; i++) {
            if (c[i] == SPACE_HALF || c[i] == SPACE_FULL) {
                count++;
                idx = i;
            }
        }
        if (count == 0) {
            return (sep == 1 || sep == 2) && part(c, 0, c.length, kind);
        }
        if (count != 1 || sep == 1) {
            return false;
        }
        return part(c, 0, idx, kind) && part(c, idx + 1, c.length, kind);
    }
}
