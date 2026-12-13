package com.mileagetechno.hikarikit.bizcore;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.math.BigInteger;
import org.junit.jupiter.api.Test;

/** 共通部品のうち、正解表では通らない守り・別の型の入口（多倍長版の端数処理・整数の平方根・null の扱い）のテスト。 */
class BizcoreGapTest {
    @Test
    void 多倍長の端数処理は番号と割る数を検査する() {
        BigInteger one = BigInteger.ONE;
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Num.roundDiv(one, BigInteger.TEN, 5)).getKind());
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Num.roundDiv(one, BigInteger.ZERO, 0)).getKind());
        assertEquals(BigInteger.valueOf(3), Num.roundDiv(BigInteger.valueOf(5), 2L, 1));
        assertEquals(BigInteger.valueOf(-3), Num.roundDiv(BigInteger.valueOf(-5), 2L, 1));
    }

    @Test
    void long版の端数処理は最小値と負の割る数を多倍長に回す() {
        // Long.MIN_VALUE ÷ 1 は long に入らないので多倍長の答えを longValue にそろえる（下位 64 ビット）
        assertEquals(Long.MIN_VALUE, Num.roundDiv(Long.MIN_VALUE, 1L, 0));
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Num.roundDiv(5L, -2L, 0)).getKind());
    }

    @Test
    void 多倍長のmuldivは答えの大きさを確かめる() {
        BigInteger b = BigInteger.valueOf(1000);
        assertEquals(1000L, Num.muldiv(b, BigInteger.valueOf(3), BigInteger.valueOf(3), 0, 5000L));
        assertEquals(-1000L, Num.muldiv(b.negate(), BigInteger.valueOf(3), BigInteger.valueOf(3), 0, 5000L));
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class,
                () -> Num.muldiv(b, BigInteger.valueOf(3), BigInteger.ONE, 0, 2999L)).getKind());
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class,
                () -> Num.muldiv(b.negate(), BigInteger.valueOf(3), BigInteger.ONE, 0, 2999L)).getKind());
    }

    @Test
    void 整数の平方根() {
        assertEquals(BigInteger.valueOf(12), Num.isqrt(BigInteger.valueOf(150)));
        assertEquals(12L, Num.isqrt(150L));
        assertEquals(0L, Num.isqrt(0L));
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Num.isqrt(BigInteger.valueOf(-1))).getKind());
    }

    @Test
    void 整数の形はnullを受けない() {
        assertFalse(Num.isIntShape(null));
    }

    @Test
    void 小数の読み取りはnullを受けない() {
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Scaled.parseDec(null)).getKind());
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> Decimal.parseDecimalParts(null, "x")).getKind());
    }

    @Test
    void 十のべきは18乗まで() {
        assertEquals(BigInteger.TEN.pow(18), Scaled.pow10(18));
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class, () -> Scaled.pow10(19)).getKind());
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class, () -> Scaled.pow10(-1)).getKind());
    }

    @Test
    void 読み取りの誤りは場所つきでも作れる() {
        HikariKitError e = HikariKitError.parse("読めません", "列");
        assertEquals(ErrorKind.PARSE, e.getKind());
        assertEquals("列", e.getWhere());
    }
}
