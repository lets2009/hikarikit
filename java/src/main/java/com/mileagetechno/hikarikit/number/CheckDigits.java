package com.mileagetechno.hikarikit.number;

import com.mileagetechno.hikarikit.ComErrorDetail;

/**
 * 番号の検査用数字（チェックデジット）。
 *
 * <p>{@code isValid*} は形式の検査だけを行う（実在する番号かどうかは分からない）。
 * 桁数違い・数字以外を含む入力は false。入力の空白やハイフンは取り除かないので、
 * 必要なら先に {@link #normalize(String)} を通す。</p>
 *
 * <p>{@code *CheckDigit} は検査用数字を除いた部分から検査用数字（0〜9）を計算する。
 * 不正な入力は {@link HikariKitNumberException}。</p>
 */
public final class CheckDigits {

    private CheckDigits() {
    }

    // ---- 個人番号（マイナンバー） ------------------------------------------

    /**
     * 個人番号の検査用数字（番号法施行令 第 8 条）。
     * @param body 先頭 11 桁
     */
    public static int myNumberCheckDigit(String body) {
        try {
            return implMyNumberCheckDigit(body);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT, new Object[] {body});
        }
    }

    private static int implMyNumberCheckDigit(String body) {
        requireDigits(body, 11, "個人番号の先頭 11 桁");
        int sum = 0;
        for (int n = 1; n <= 11; n++) {
            int p = body.charAt(11 - n) - '0';
            int q = n <= 6 ? n + 1 : n - 5;
            sum += p * q;
        }
        int r = sum % 11;
        return r <= 1 ? 0 : 11 - r;
    }

    /** 個人番号（12 桁）として正しいか */
    public static boolean isValidMyNumber(String s) {
        return isDigits(s, 12) && myNumberCheckDigit(s.substring(0, 11)) == s.charAt(11) - '0';
    }

    // ---- 法人番号 -----------------------------------------------------------

    /**
     * 法人番号の検査用数字（法人番号の指定等に関する省令 第 2 条）。法人番号では先頭の 1 桁になる。
     * @param body 基礎番号 12 桁
     */
    public static int corporateNumberCheckDigit(String body) {
        try {
            return implCorporateNumberCheckDigit(body);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT, new Object[] {body});
        }
    }

    private static int implCorporateNumberCheckDigit(String body) {
        requireDigits(body, 12, "法人番号の基礎番号 12 桁");
        int sum = 0;
        for (int n = 1; n <= 12; n++) {
            int p = body.charAt(12 - n) - '0';
            sum += p * (n % 2 == 1 ? 1 : 2);
        }
        return 9 - sum % 9;
    }

    /** 法人番号（13 桁）として正しいか */
    public static boolean isValidCorporateNumber(String s) {
        return isDigits(s, 13) && corporateNumberCheckDigit(s.substring(1)) == s.charAt(0) - '0';
    }

    /** 適格請求書発行事業者の登録番号（"T" ＋ 13 桁）として正しいか。T は半角大文字のみ */
    public static boolean isValidInvoiceNumber(String s) {
        return s != null && s.length() == 14 && s.charAt(0) == 'T' && isValidCorporateNumber(s.substring(1));
    }

    // ---- GTIN（JAN など） ----------------------------------------------------

    /**
     * GTIN（JAN・EAN-13 / EAN-8 / UPC-A / ITF-14）の検査用数字。
     * @param body 検査用数字を除いた 7・11・12・13 桁
     */
    public static int gtinCheckDigit(String body) {
        try {
            return implGtinCheckDigit(body);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT, new Object[] {body});
        }
    }

    private static int implGtinCheckDigit(String body) {
        requireDigits(body, -1, "GTIN");
        int len = body.length();
        if (len != 7 && len != 11 && len != 12 && len != 13) {
            throw new HikariKitNumberException(NumberErrorCodes.BAD_GTIN_LENGTH, "GTIN の桁数が不正です（検査用数字を除いて 7・11・12・13 桁）");
        }
        int sum = 0;
        for (int n = 1; n <= len; n++) {
            int p = body.charAt(len - n) - '0';
            sum += p * (n % 2 == 1 ? 3 : 1);
        }
        return (10 - sum % 10) % 10;
    }

    /** GTIN（8・12・13・14 桁）として正しいか */
    public static boolean isValidGtin(String s) {
        if (!isDigits(s, -1)) {
            return false;
        }
        int len = s.length();
        if (len != 8 && len != 12 && len != 13 && len != 14) {
            return false;
        }
        return gtinCheckDigit(s.substring(0, len - 1)) == s.charAt(len - 1) - '0';
    }

    // ---- Luhn ---------------------------------------------------------------

    /** Luhn（クレジットカード番号など）の検査用数字。body は 1 桁以上 */
    public static int luhnCheckDigit(String body) {
        try {
            return implLuhnCheckDigit(body);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, NumberErrorCodes.LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT, new Object[] {body});
        }
    }

    private static int implLuhnCheckDigit(String body) {
        requireDigits(body, -1, "Luhn");
        int len = body.length();
        int sum = 0;
        for (int n = 1; n <= len; n++) {
            int x = body.charAt(len - n) - '0';
            if (n % 2 == 1) {
                x *= 2;
                if (x > 9) {
                    x -= 9;
                }
            }
            sum += x;
        }
        return (10 - sum % 10) % 10;
    }

    /** Luhn で正しいか（2 桁以上） */
    public static boolean isValidLuhn(String s) {
        if (!isDigits(s, -1) || s.length() < 2) {
            return false;
        }
        return luhnCheckDigit(s.substring(0, s.length() - 1)) == s.charAt(s.length() - 1) - '0';
    }

    // ---- 正規化 ---------------------------------------------------------------

    /** 全角英数を半角に、空白（半角・全角）とハイフン類（- ‐ − ー － ―）を取り除く。null は null */
    public static String normalize(String s) {
        if (s == null) {
            return null;
        }
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case ' ':
                case '　':
                case '-':
                case '‐':
                case '−':
                case 'ー':
                case '－':
                case '―':
                    continue;
                default:
                    break;
            }
            if ((c >= '０' && c <= '９') || (c >= 'Ａ' && c <= 'Ｚ') || (c >= 'ａ' && c <= 'ｚ')) {
                c = (char) (c - 0xFEE0);
            }
            sb.append(c);
        }
        return sb.toString();
    }

    // ---- 内部 -----------------------------------------------------------------

    /** 半角数字だけで、len 桁（len<0 なら 1 桁以上） */
    private static boolean isDigits(String s, int len) {
        if (s == null || s.isEmpty() || (len >= 0 && s.length() != len)) {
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

    private static void requireDigits(String s, int len, String what) {
        if (!isDigits(s, len)) {
            throw new HikariKitNumberException(NumberErrorCodes.BAD_DIGITS, what + "は半角数字" + (len >= 0 ? len + " 桁" : "") + "で指定してください");
        }
    }
}
