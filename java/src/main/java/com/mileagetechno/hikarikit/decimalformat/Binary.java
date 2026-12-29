package com.mileagetechno.hikarikit.decimalformat;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.bizcore.BizcoreErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Num;
import java.math.BigInteger;

/** バイナリ（COMP）。桁数でバイト数が決まる（table 0 は 2-4-8・1 は 1-2-4-8）。 */
public final class Binary {
    private Binary() {
    }

    private static int binSize(int digits, int table) {
        if (table == 0) {
            return digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
        }
        return digits <= 2 ? 1 : digits <= 4 ? 2 : digits <= 9 ? 4 : 8;
    }

    /**
     * 桁数 → バイト数。
     *
     * @param digits 桁数（1〜18）
     * @param table 0 は 2-4-8・1 は 1-2-4-8
     * @return バイト数
     */
    public static int size(int digits, int table) {
        try {
            return implSize(digits, table);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_SIZE, new Object[] {digits, table});
        }
    }

    private static int implSize(int digits, int table) {
        Core.checkEnum(table, 2);
        Core.checkDigits(digits);
        return binSize(digits, table);
    }

    /**
     * 値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ RANGE・1 桁数で上位を切り捨てる・
     * 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。
     *
     * @param value 値
     * @param digits 桁数（1〜18）
     * @param signed 符号つきか
     * @param endian 0 ビッグ・1 リトル
     * @param table バイト数の表
     * @param overflow あふれの扱い
     * @return バイト列
     */
    public static byte[] encode(long value, int digits, boolean signed, int endian, int table, int overflow) {
        try {
            return implEncode(value, digits, signed, endian, table, overflow);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_ENCODE, new Object[] {value, digits, signed, endian, table, overflow});
        }
    }

    private static byte[] implEncode(long value, int digits, boolean signed, int endian, int table, int overflow) {
        Core.checkEnum(endian, 2);
        Core.checkEnum(table, 2);
        Core.checkEnum(overflow, 3);
        Num.checkLongArg(value);
        Core.checkDigits(digits);
        int size = binSize(digits, table);
        BigInteger mod = BigInteger.ONE.shiftLeft(size * 8);
        BigInteger v;
        if (overflow == 2) {
            v = BigInteger.valueOf(value).mod(mod);
        } else {
            long[] ab = Core.storeMagnitude(value, digits, signed, overflow);
            BigInteger a = BigInteger.valueOf(ab[0]);
            v = (ab[1] == 1 ? a.negate() : a).mod(mod);
        }
        byte[] out = new byte[size];
        for (int i = 0; i < size; i++) {
            int b = v.shiftRight(8 * i).intValue() & 0xFF;
            out[endian == 0 ? size - 1 - i : i] = (byte) b;
        }
        return out;
    }

    /**
     * バイナリを読む。長さが合わなければ PARSE。check なら PICTURE の桁数に収まらない値は RANGE。
     *
     * @param data バイト列
     * @param digits 桁数（1〜18）
     * @param signed 符号つきか
     * @param endian 0 ビッグ・1 リトル
     * @param table バイト数の表
     * @param check PICTURE の桁数を確かめるか
     * @return 値
     */
    public static long decode(byte[] data, int digits, boolean signed, int endian, int table, boolean check) {
        try {
            return implDecode(data, digits, signed, endian, table, check);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, DecimalFormatErrorCodes.LOOK_BINARY_DECODE, new Object[] {data, digits, signed, endian, table, check});
        }
    }

    private static long implDecode(byte[] data, int digits, boolean signed, int endian, int table, boolean check) {
        Core.checkEnum(endian, 2);
        Core.checkEnum(table, 2);
        Core.checkDigits(digits);
        int size = binSize(digits, table);
        if (data.length != size) {
            throw HikariKitError.parse("バイト数が合いません", null, DecimalFormatErrorCodes.BYTE_LENGTH_MISMATCH);
        }
        BigInteger v = BigInteger.ZERO;
        for (int i = 0; i < size; i++) {
            int b = data[endian == 0 ? i : size - 1 - i] & 0xFF;
            v = v.shiftLeft(8).or(BigInteger.valueOf(b));
        }
        if (signed && v.compareTo(BigInteger.ONE.shiftLeft(size * 8 - 1)) >= 0) {
            v = v.subtract(BigInteger.ONE.shiftLeft(size * 8));
        }
        if (v.abs().compareTo(Num.I64) > 0) {
            throw HikariKitError.range("64 ビットに入りません", BizcoreErrorCodes.INT64_OVERFLOW);
        }
        if (check && v.abs().compareTo(BigInteger.TEN.pow(digits)) >= 0) {
            throw HikariKitError.range("PICTURE の桁数に収まりません", DecimalFormatErrorCodes.PICTURE_OVERFLOW);
        }
        return v.longValue();
    }
}
