package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorDetail;
import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/**
 * IBM の EBCDIC（日本語）。ccsid は 37・290・930・939・1390・1399（それ以外は !INVALID）。
 * 漢字混在の表はシフトコード（0E で入り 0F で戻る）。埋め込んだ表だけで変換する。
 */
public final class Ebcdic {
    private Ebcdic() {
    }

    /**
     * 文字列 → EBCDIC のバイト列。
     *
     * @param onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす
     */
    public static byte[] encode(String s, int ccsid, int onError) {
        try {
            return implEncode(s, ccsid, onError);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_EBCDIC_ENCODE, new Object[] {s, ccsid, onError});
        }
    }

    private static byte[] implEncode(String s, int ccsid, int onError) {
        TableCodec c = EbcdicTables.codec(ccsid);
        if (onError < 0 || onError > 2) {
            throw HikariKitError.invalidMsg("変換できない文字の扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        return c.encode(s.codePoints().toArray(), onError);
    }

    /**
     * EBCDIC のバイト列 → 文字列。
     *
     * @param onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす
     */
    public static String decode(byte[] data, int ccsid, int onError) {
        try {
            return implDecode(data, ccsid, onError);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_EBCDIC_DECODE, new Object[] {data, ccsid, onError});
        }
    }

    private static String implDecode(byte[] data, int ccsid, int onError) {
        TableCodec c = EbcdicTables.codec(ccsid);
        if (onError < 0 || onError > 2) {
            throw HikariKitError.invalidMsg("読めないバイトの扱いが不正です", ComErrorCodes.BAD_ENUM);
        }
        return c.decode(data, onError);
    }

    /** 変換できない最初の文字の位置（結合の並びは 1 つの単位）。無ければ -1。 */
    public static long findUnconvertible(String s, int ccsid) {
        try {
            return implFindUnconvertible(s, ccsid);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_EBCDIC_FIND_UNCONVERTIBLE, new Object[] {s, ccsid});
        }
    }

    private static long implFindUnconvertible(String s, int ccsid) {
        TableCodec c = EbcdicTables.codec(ccsid);
        int[] cps = s.codePoints().toArray();
        int i = 0;
        while (i < cps.length) {
            TableCodec.Found r = c.find(cps, i);
            if (r == null) {
                return i;
            }
            i += r.length;
        }
        return -1;
    }

    /** EBCDIC として読めるか（シフトの閉じ忘れも誤り）。 */
    public static boolean isValid(byte[] data, int ccsid) {
        try {
            return implIsValid(data, ccsid);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, EncodingErrorCodes.LOOK_EBCDIC_IS_VALID, new Object[] {data, ccsid});
        }
    }

    private static boolean implIsValid(byte[] data, int ccsid) {
        TableCodec c = EbcdicTables.codec(ccsid);
        try {
            c.decode(data, 0);
            return true;
        } catch (HikariKitError e) {
            return false;
        }
    }
}
