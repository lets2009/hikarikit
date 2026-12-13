package com.mileagetechno.hikarikit.aggregate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/** aggregate の内部部品のうち、正解表では通らない分岐。 */
class AggregateGapTest {
    @Test
    void コードポイント順の比べ() {
        assertEquals(0, AggUtil.CODEPOINT.compare("abc", "abc"));
        assertTrue(AggUtil.CODEPOINT.compare("ab", "ac") < 0);
        assertTrue(AggUtil.CODEPOINT.compare("ac", "ab") > 0);
        // 先頭が同じで長さだけ違う
        assertTrue(AggUtil.CODEPOINT.compare("ab", "abc") < 0);
        assertTrue(AggUtil.CODEPOINT.compare("abc", "ab") > 0);
        // サロゲートペア（U+20BB7）が同じ文字として進み、BMP の後ろの文字との順は UTF-16 でなくコードポイントで決まる
        assertTrue(AggUtil.CODEPOINT.compare("\uD842\uDFB7a", "\uD842\uDFB7b") < 0);
        assertTrue(AggUtil.CODEPOINT.compare("\uFF5E", "\uD842\uDFB7") < 0);
    }
}
