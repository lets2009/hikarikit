package com.mileagetechno.hikarikit.money;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;

/**
 * 数を漢数字・大字で書く。0 以上 1 京（10^16）未満。
 *
 * <ul>
 * <li>漢数字: 12345 → 一万二千三百四十五（十・百・千の前の 一 は書かない。万・億・兆の前は書く）</li>
 * <li>大字: 12345 → 壱万弐千参百四拾五（壱 弐 参 拾 を使い、十・百・千の前の 1 も書く。書き換えを防ぐため）</li>
 * </ul>
 */
public final class KanjiNumbers {

    private static final String DIGITS = "〇一二三四五六七八九";
    private static final String[] GROUP_UNITS = {"", "万", "億", "兆"};
    private static final long MAX = 10_000_000_000_000_000L;

    private KanjiNumbers() {
    }

    /** 漢数字。0 は「零」 */
    public static String toKanji(long n) {
        try {
            return implToKanji(n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_KANJI, new Object[] {n});
        }
    }

    private static String implToKanji(long n) {
        return build(n, false);
    }

    /** 大字（壱 弐 参 拾）。0 は「零」 */
    public static String toDaiji(long n) {
        try {
            return implToDaiji(n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_TO_DAIJI, new Object[] {n});
        }
    }

    private static String implToDaiji(long n) {
        return build(n, true);
    }

    /** 領収書の金額欄の書き方: 金壱万弐千参百四拾五円也（1 以上） */
    public static String receiptAmount(long n) {
        try {
            return implReceiptAmount(n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT, new Object[] {n});
        }
    }

    private static String implReceiptAmount(long n) {
        if (n <= 0 || n >= MAX) {
            throw new HikariKitMoneyException(MoneyErrorCodes.RECEIPT_AMOUNT_OUT_OF_RANGE, "金額が範囲外です（1 以上 1 京未満）");
        }
        return "金" + toDaiji(n) + "円也";
    }

    /** 3 桁区切り（-1234567 → -1,234,567） */
    public static String withCommas(long n) {
        try {
            return implWithCommas(n);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, MoneyErrorCodes.LOOK_KANJI_NUMBERS_WITH_COMMAS, new Object[] {n});
        }
    }

    private static String implWithCommas(long n) {
        if (n == Long.MIN_VALUE) {
            throw new HikariKitMoneyException(ComErrorCodes.INT64_MIN, "範囲外です");
        }
        String s = Long.toString(Math.abs(n));
        StringBuilder sb = new StringBuilder();
        int first = s.length() % 3 == 0 ? 3 : s.length() % 3;
        sb.append(s, 0, first);
        for (int i = first; i < s.length(); i += 3) {
            sb.append(',').append(s, i, i + 3);
        }
        return (n < 0 ? "-" : "") + sb;
    }

    private static String build(long n, boolean daiji) {
        if (n < 0 || n >= MAX) {
            throw new HikariKitMoneyException(MoneyErrorCodes.KANJI_OUT_OF_RANGE, "範囲外です（0 以上 1 京未満）");
        }
        if (n == 0) {
            return "零";
        }
        StringBuilder sb = new StringBuilder();
        long[] pow = {1L, 10_000L, 100_000_000L, 1_000_000_000_000L};
        for (int gi = 3; gi >= 0; gi--) {
            int g = (int) (n / pow[gi] % 10000);
            if (g == 0) {
                continue;
            }
            int[] vals = {1000, 100, 10, 1};
            String[] units = {"千", "百", "十", ""};
            for (int k = 0; k < 4; k++) {
                int d = g / vals[k] % 10;
                if (d == 0) {
                    continue;
                }
                if (!(d == 1 && k < 3 && !daiji)) {
                    sb.append(digit(d, daiji));
                }
                sb.append(daiji && k == 2 ? "拾" : units[k]);
            }
            sb.append(GROUP_UNITS[gi]);
        }
        return sb.toString();
    }

    private static char digit(int d, boolean daiji) {
        if (daiji) {
            switch (d) {
                case 1: return '壱';
                case 2: return '弐';
                case 3: return '参';
                default: break;
            }
        }
        return DIGITS.charAt(d);
    }
}
