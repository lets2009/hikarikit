package com.mileagetechno.hikarikit.validate;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.migrate.MigrateCore.isDig;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.datescalc.DateCore;
import com.mileagetechno.hikarikit.datestext.DateText;
import com.mileagetechno.hikarikit.migrate.MigrateCore;
import java.util.ArrayList;
import java.util.List;

/** 値 1 つの形の検査: 整数・小数・日付・時刻・年月・郵便番号・メール・文字の種類・マスク・数の比較（関数 id {@code validate.value.*}）。 */
public final class ValueCheck {
    private ValueCheck() {
    }

    /** 日付の形（YYYY-MM-DD など）を読む。sep が空なら YYYYMMDD。読めなければ null。{年, 月, 日}。 */
    static int[] dateParts(String t, String sep) {
        String y;
        String m;
        String d;
        if (!sep.isEmpty()) {
            char s = sep.charAt(0);
            if (t.length() != 10 || t.charAt(4) != s || t.charAt(7) != s) {
                return null;
            }
            y = t.substring(0, 4);
            m = t.substring(5, 7);
            d = t.substring(8);
        } else {
            if (t.length() != 8) {
                return null;
            }
            y = t.substring(0, 4);
            m = t.substring(4, 6);
            d = t.substring(6);
        }
        if (!isDig(y) || !isDig(m) || !isDig(d)) {
            return null;
        }
        int yy = Integer.parseInt(y);
        int mm = Integer.parseInt(m);
        int dd = Integer.parseInt(d);
        if (yy < 1 || mm < 1 || mm > 12 || dd < 1 || dd > DateCore.dim(yy, mm)) {
            return null;
        }
        return new int[] {yy, mm, dd};
    }

    private static boolean atext(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || "!#$%&'*+/=?^_`{|}~.-".indexOf(c) >= 0;
    }

    private static boolean alnum(char c) {
        return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9');
    }

    private static boolean inClass(int bit, int o) {
        switch (bit) {
            case 1:
                return o >= 0x30 && o <= 0x39;
            case 2:
                return o >= 0x41 && o <= 0x5A;
            case 4:
                return o >= 0x61 && o <= 0x7A;
            case 8:
                return o >= 0x21 && o <= 0x7E && !((o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A));
            case 16:
                return o == 0x20;
            case 32:
                return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
            case 64:
                return (o >= 0x3041 && o <= 0x3096) || o == 0x30FC;
            case 128:
                return o >= 0xFF61 && o <= 0xFF9F;
            case 256:
                return o == 0x3000;
            case 512:
                return (o >= 0xFF10 && o <= 0xFF19) || (o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A);
            default:
                return (o >= 0x4E00 && o <= 0x9FFF) || (o >= 0x3400 && o <= 0x4DBF) || o == 0x3005 || o == 0x3006;
        }
    }

    /** マスクの要素。kind は 'l' リテラル・それ以外は 9 A a Z N * K。 */
    static final class MaskItem {
        final char kind;
        final int ch;

        MaskItem(char kind, int ch) {
            this.kind = kind;
            this.ch = ch;
        }
    }

    static List<MaskItem> maskParse(String mask) {
        List<MaskItem> out = new ArrayList<MaskItem>();
        int i = 0;
        while (i < mask.length()) {
            int c = mask.codePointAt(i);
            int n = Character.charCount(c);
            if (c == '\\') {
                if (i + n >= mask.length()) {
                    throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK);
                }
                int d = mask.codePointAt(i + n);
                out.add(new MaskItem('l', d));
                i += n + Character.charCount(d);
            } else {
                boolean cls = c < 128 && "9AaZN*K".indexOf(c) >= 0;
                out.add(new MaskItem(cls ? (char) c : 'l', c));
                i += n;
            }
        }
        return out;
    }

    private static boolean maskOk(MaskItem m, int o) {
        switch (m.kind) {
            case 'l':
                return o == m.ch;
            case '9':
                return o >= 0x30 && o <= 0x39;
            case 'A':
                return o >= 0x41 && o <= 0x5A;
            case 'a':
                return o >= 0x61 && o <= 0x7A;
            case 'Z':
                return (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
            case 'N':
                return (o >= 0x30 && o <= 0x39) || (o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A);
            case '*':
                return true;
            default:
                return (o >= 0x30A1 && o <= 0x30F6) || o == 0x30FB || o == 0x30FC;
        }
    }

    /** 日付の読み取り（和暦・漢数字なども）で読めるか。 */
    private static boolean dateOk(String t) {
        try {
            DateText.parseDate(t);
        } catch (HikariKitError | HikariKitDateException e) {
            return false;
        }
        return true;
    }

    /** 整数の形か調べる。 */
    public static boolean isInteger(String t) {
        String body = (t.startsWith("+") || t.startsWith("-")) ? t.substring(1) : t;
        return isDig(body) && body.length() <= 38;
    }

    /** DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる。 */
    public static boolean isDecimal(String t, int prec, int scale) {
        try {
            return implIsDecimal(t, prec, scale);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_DECIMAL, new Object[] {t, prec, scale});
        }
    }

    private static boolean implIsDecimal(String t, int prec, int scale) {
        if (prec < 1 || prec > 38 || scale < 0 || scale > prec) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_DECIMAL_SPEC);
        }
        String body = (t.startsWith("+") || t.startsWith("-")) ? t.substring(1) : t;
        int dot = body.indexOf('.');
        String ip = dot < 0 ? body : body.substring(0, dot);
        String fp = dot < 0 ? "" : body.substring(dot + 1);
        if (!isDig(ip) || (dot >= 0 && !isDig(fp))) {
            return false;
        }
        int z = 0;
        while (z < ip.length() && ip.charAt(z) == '0') {
            z++;
        }
        return fp.length() <= scale && ip.length() - z <= prec - scale;
    }

    /** 日付の形か調べる（mode 0 YYYY-MM-DD・1 区切り違いも・2 和暦などの読み取りで読めるか）。 */
    public static boolean isDate(String t, int mode) {
        try {
            return implIsDate(t, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_DATE, new Object[] {t, mode});
        }
    }

    private static boolean implIsDate(String t, int mode) {
        if (mode < 0 || mode > 2) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        if (mode == 2) {
            return dateOk(t);
        }
        if (dateParts(t, "-") != null) {
            return true;
        }
        return mode == 1 && (dateParts(t, "/") != null || dateParts(t, "") != null);
    }

    /** 時刻の形か調べる（mode 0 HH:MM・1 24:00 も・2 HH:MM:SS）。 */
    public static boolean isTime(String t, int mode) {
        try {
            return implIsTime(t, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_TIME, new Object[] {t, mode});
        }
    }

    private static boolean implIsTime(String t, int mode) {
        if (mode < 0 || mode > 2) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        int n = mode == 2 ? 8 : 5;
        if (t.length() != n || t.charAt(2) != ':' || (mode == 2 && t.charAt(5) != ':')) {
            return false;
        }
        String hh = t.substring(0, 2);
        String mm = t.substring(3, 5);
        String ss = mode == 2 ? t.substring(6) : "00";
        if (!isDig(hh) || !isDig(mm) || !isDig(ss)) {
            return false;
        }
        int h = Integer.parseInt(hh);
        int m = Integer.parseInt(mm);
        int s = Integer.parseInt(ss);
        if (mode == 1 && h == 24) {
            return m == 0;
        }
        return h <= 23 && m <= 59 && s <= 59;
    }

    /** 年月（YYYY-MM）の形か調べる。 */
    public static boolean isYearMonth(String t) {
        if (t.length() != 7 || t.charAt(4) != '-' || !isDig(t.substring(0, 4)) || !isDig(t.substring(5))) {
            return false;
        }
        int m = Integer.parseInt(t.substring(5));
        return Integer.parseInt(t.substring(0, 4)) >= 1 && m >= 1 && m <= 12;
    }

    /** 郵便番号の形か調べる（存在は調べない）。 */
    public static boolean isPostal(String t, int mode) {
        try {
            return implIsPostal(t, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_POSTAL, new Object[] {t, mode});
        }
    }

    private static boolean implIsPostal(String t, int mode) {
        if (mode < 0 || mode > 1) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        if (t.length() == 8 && t.charAt(3) == '-') {
            return isDig(t.substring(0, 3)) && isDig(t.substring(4));
        }
        return mode == 1 && t.length() == 7 && isDig(t);
    }

    /** メールアドレスの形か調べる。 */
    public static boolean isEmail(String t, int mode) {
        try {
            return implIsEmail(t, mode);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_EMAIL, new Object[] {t, mode});
        }
    }

    private static boolean implIsEmail(String t, int mode) {
        if (mode < 0 || mode > 1) {
            throw HikariKitError.invalid(null, "不正な値です", ComErrorCodes.BAD_ENUM);
        }
        if (MigrateCore.cpLen(t) > 254) {
            return false;
        }
        int at = t.indexOf('@');
        if (at < 0 || t.indexOf('@', at + 1) >= 0) {
            return false;
        }
        String local = t.substring(0, at);
        String domain = t.substring(at + 1);
        int ll = MigrateCore.cpLen(local);
        if (ll < 1 || ll > 64) {
            return false;
        }
        for (int i = 0; i < local.length(); i++) {
            if (!atext(local.charAt(i))) {
                return false;
            }
        }
        if (mode == 0 && (local.charAt(0) == '.' || local.charAt(local.length() - 1) == '.' || local.indexOf("..") >= 0)) {
            return false;
        }
        List<String> labels = MigrateCore.splitStr(domain, ".");
        if (labels.size() < 2) {
            return false;
        }
        for (String lb : labels) {
            int n = MigrateCore.cpLen(lb);
            if (n < 1 || n > 63 || lb.charAt(0) == '-' || lb.charAt(lb.length() - 1) == '-') {
                return false;
            }
            for (int i = 0; i < lb.length(); i++) {
                char c = lb.charAt(i);
                if (!alnum(c) && c != '-') {
                    return false;
                }
            }
        }
        return !isDig(labels.get(labels.size() - 1));
    }

    /** 使える文字の種類だけでできているか調べる（classes は 1〜2047 のビットの和）。 */
    public static boolean isCharset(String t, int classes) {
        try {
            return implIsCharset(t, classes);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_IS_CHARSET, new Object[] {t, classes});
        }
    }

    private static boolean implIsCharset(String t, int classes) {
        if (classes < 1 || classes > 2047) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_CHARSET_CLASSES);
        }
        for (int i = 0; i < t.length();) {
            int o = t.codePointAt(i);
            i += Character.charCount(o);
            boolean ok = false;
            for (int bit = 1; bit <= 1024 && !ok; bit <<= 1) {
                if ((classes & bit) != 0 && inClass(bit, o)) {
                    ok = true;
                }
            }
            if (!ok) {
                return false;
            }
        }
        return true;
    }

    /** 型（マスク）に合うか調べる（999-9999 など）。 */
    public static boolean matchesMask(String t, String mask) {
        try {
            return implMatchesMask(t, mask);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_MATCHES_MASK, new Object[] {t, mask});
        }
    }

    private static boolean implMatchesMask(String t, String mask) {
        List<MaskItem> m = maskParse(mask);
        if (m.isEmpty()) {
            throw HikariKitError.invalid(null, "不正な値です", ValidateErrorCodes.BAD_MASK);
        }
        if (MigrateCore.cpLen(t) != m.size()) {
            return false;
        }
        int k = 0;
        for (int i = 0; i < t.length(); k++) {
            int o = t.codePointAt(i);
            i += Character.charCount(o);
            if (!maskOk(m.get(k), o)) {
                return false;
            }
        }
        return true;
    }

    /** 2 つの数を比べる（-1・0・1）。 */
    public static int compareDecimal(String a, String b) {
        try {
            return implCompareDecimal(a, b);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ValidateErrorCodes.LOOK_VALUE_COMPARE_DECIMAL, new Object[] {a, b});
        }
    }

    private static int implCompareDecimal(String a, String b) {
        return MigrateCore.decCmp(MigrateCore.readNumber(a, 0), MigrateCore.readNumber(b, 0));
    }
}
