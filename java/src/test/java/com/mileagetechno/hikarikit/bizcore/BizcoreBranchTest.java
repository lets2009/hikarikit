package com.mileagetechno.hikarikit.bizcore;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.math.BigInteger;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 共通部品の守り（呼び出し側が先に弾くので正解表では通らない入口）の分岐のテスト。 */
class BizcoreBranchTest {
    private static ErrorKind kindOf(Runnable r) {
        return assertThrows(HikariKitError.class, r::run).getKind();
    }

    @Test
    void エラーの文は空ならエラーの種類の名前になる() {
        assertEquals("INVALID", new HikariKitError(ErrorKind.INVALID, null, null).getMessage());
        assertEquals("RANGE", new HikariKitError(ErrorKind.RANGE, "", null).getMessage());
        assertEquals("文", new HikariKitError(ErrorKind.PARSE, "文", null).getMessage());
    }

    @Test
    void 場所つきの不正な値は場所があるときだけ括弧を付ける() {
        assertEquals("文", HikariKitError.invalid(null, "文").getMessage());
        assertEquals("文", HikariKitError.invalid("", "文").getMessage());
        assertEquals("文（場所）", HikariKitError.invalid("場所", "文").getMessage());
    }

    @Test
    void 表の列の数の誤りは許す数を全部並べる() {
        List<List<String>> rows = Collections.singletonList(Arrays.asList("a", "b", "c", "d"));
        HikariKitError e = assertThrows(HikariKitError.class, () -> Table.needColumns(rows, 2, 3));
        assertEquals(ErrorKind.PROTOCOL, e.getKind());
        assertTrue(e.getMessage().contains("2・3"));
        assertEquals(rows, Table.needColumns(rows, 4));
    }

    @Test
    void 数字だけの判定はnullと空を受けない() {
        assertFalse(Num.isAsciiDigits(null));
        assertFalse(Num.isAsciiDigits(""));
        assertTrue(Num.isAsciiDigits("0123"));
    }

    @Test
    void 端数処理の番号の範囲() {
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.checkRoundMode(-1, false)));
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.checkRoundMode(4, false)));
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.checkRoundMode(5, true)));
        assertEquals(4, Num.checkRoundMode(4, true));
        assertEquals(3, Num.checkRoundMode(3, false));
    }

    @Test
    void 負の端数処理の番号は多倍長版もlong版も不正() {
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.roundDiv(BigInteger.ONE, BigInteger.TEN, -1)));
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.roundDiv(5L, 2L, -1)));
        assertEquals(ErrorKind.INVALID, kindOf(() -> Num.roundDiv(5L, 2L, 5)));
    }

    @Test
    void long版のmuldivは負の側の大きさも確かめる() {
        assertEquals(-1000L, Num.muldiv(-1000L, 3L, 3L, 0, 5000L));
        assertEquals(ErrorKind.RANGE, kindOf(() -> Num.muldiv(-1000L, 3L, 1L, 0, 2999L)));
        assertEquals(ErrorKind.RANGE, kindOf(() -> Num.muldiv(1000L, 3L, 1L, 0, 2999L)));
    }

    @Test
    void specがnullなら空() {
        assertTrue(Spec.parse(null, "a").isEmpty());
        assertTrue(Spec.parse("", "a").isEmpty());
        assertEquals("1", Spec.parse("a=1", "a").get("a"));
    }

    @Test
    void 小数の書き出しは負の数だけ符号を付ける() {
        assertEquals("-1.50", Scaled.fmtDec(BigInteger.valueOf(-150), 2));
        assertEquals("0.00", Scaled.fmtDec(BigInteger.ZERO, 2));
        assertEquals("-1.5", Decimal.formatDecimal(BigInteger.valueOf(-15000), 4, true));
        assertEquals("0", Decimal.formatDecimal(BigInteger.ZERO, 4, true));
    }
}
