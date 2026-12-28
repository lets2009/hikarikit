package com.mileagetechno.hikarikit.numtext;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.math.BigInteger;

/** numtext の内部の部品（引数の確かめ・定数）。公開しない。 */
final class Check {
    private Check() {
    }

    /** 金額（円）の絶対値はこの値未満（10^15）。 */
    static final BigInteger AMOUNT_LIMIT = BigInteger.TEN.pow(15);
    /** 固定小数（整数）の絶対値はこの値未満（10^18）。 */
    static final BigInteger FIXED_LIMIT = BigInteger.TEN.pow(18);

    /** 端数処理の番号は 0〜3。外は INVALID。 */
    static void mode(int mode) {
        if (mode < 0 || mode > 3) {
            throw HikariKitError.invalidMsg("端数処理の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** 列挙の番号は 0〜n−1。外は INVALID。 */
    static void enumRange(int v, int n) {
        if (v < 0 || v >= n) {
            throw HikariKitError.invalidMsg("番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    /** s を 3 桁ごとに , で区切る（s は 0 以上の ASCII の数字だけ・先頭の 0 なし）。 */
    static String commas(String s) {
        StringBuilder sb = new StringBuilder();
        int n = s.length();
        for (int i = 0; i < n; i++) {
            if (i > 0 && (n - i) % 3 == 0) {
                sb.append(',');
            }
            sb.append(s.charAt(i));
        }
        return sb.toString();
    }
}
