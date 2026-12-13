package com.mileagetechno.hikarikit.bizcore

import java.math.BigInteger
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test

/** 共通部品（bizcore）のテスト: 端数処理・muldiv・整数と小数の読み取り・spec・表の形（python/tests/test_bizcore.py と同じ）。 */
class BizcoreTest {
    private fun code(f: () -> Unit): String {
        try {
            f()
        } catch (e: HikariKitError) {
            return e.code()
        }
        return "OK"
    }

    @Test
    fun 端数処理は0を中心に対称() {
        val cases = arrayOf(
            longArrayOf(5, 2, 2, 3, 3, 2, 2), longArrayOf(7, 2, 3, 4, 4, 4, 3), longArrayOf(-5, 2, -2, -3, -3, -2, -2),
            longArrayOf(-7, 3, -2, -2, -3, -2, -2), longArrayOf(6, 3, 2, 2, 2, 2, 2), longArrayOf(0, 7, 0, 0, 0, 0, 0),
        )
        for (c in cases) {
            for (m in 0 until 5) {
                assertEquals(c[2 + m], Num.roundDiv(c[0], c[1], m), "${c[0]}/${c[1]} mode $m")
                assertEquals(BigInteger.valueOf(c[2 + m]), Num.roundDiv(BigInteger.valueOf(c[0]), BigInteger.valueOf(c[1]), m))
            }
        }
    }

    @Test
    fun 番号の誤りと割る数() {
        assertEquals("!INVALID", code { Num.roundDiv(1L, 2L, 5) })
        assertEquals("!INVALID", code { Num.roundDiv(1L, 0L, 0) })
    }

    @Test
    fun muldivは答えが入れば返す() {
        val big = 1000000000000000000L
        assertEquals(big, Num.muldiv(big, big, big, 0))
        assertEquals(Long.MAX_VALUE, Num.muldiv(Long.MAX_VALUE, 3, 3, 0))
        assertEquals("!RANGE", code { Num.muldiv(1L shl 62, 4, 2, 0) })
        assertEquals(-3L, Num.muldiv(-5, 3, 5, 1))
        assertEquals(334L, Num.muldiv(1000, 1, 3, 2))
    }

    @Test
    fun 整数はASCIIだけ() {
        assertEquals(-12L, Num.parseAsciiInt("-12", "x"))
        val many = "1".repeat(19)
        for (bad in listOf("+1", " 1", "１", "1_0", "", "-", many)) {
            assertEquals("!INVALID@x", code { Num.parseAsciiInt(bad, "x") }, bad)
        }
        assertEquals("!RANGE", code { Num.parseAsciiInt("11", null, 10L, "x", true) })
    }

    @Test
    fun 小数() {
        assertEquals(1500L, Decimal.parseDecimal("1.5", 3, false, null))
        assertEquals(-50L, Decimal.parseDecimal("-0.05", 3, true, null))
        for (bad in listOf(".5", "5.", "1e3", "１.5", "-1")) {
            assertEquals("!INVALID", code { Decimal.parseDecimal(bad, 3, false, null) }, bad)
        }
        assertEquals("!INVALID", code { Decimal.parseDecimal("1.2345", 3, false, null) })
        assertEquals("-1.50", Decimal.formatDecimal(-150L, 2))
        assertEquals("1.5", Decimal.formatDecimal(150L, 2, true))
        assertEquals("2", Decimal.formatDecimal(200L, 2, true))
        assertEquals("0.00", Decimal.formatDecimal(0L, 2))
    }

    @Test
    fun spec() {
        assertEquals(linkedMapOf("a" to "1", "b" to ""), Spec.parse("a=1;;b=;", "a", "b"))
        assertEquals("!INVALID@spec", code { Spec.parse("a", "a") })
        assertEquals("!INVALID@spec", code { Spec.parse("=1", "a") })
        assertEquals("!INVALID@c", code { Spec.parse("c=1", "a") })
        assertEquals("!INVALID@a", code { Spec.parse("a=1;a=2", "a") })
        assertEquals("!INVALID@a", code { Spec.parse("", listOf("a"), listOf("a")) })
        val sp = linkedMapOf("a" to " 1")
        assertEquals("!INVALID@a", code { Spec.specInt(sp, "a", null, null) })
        assertEquals(5L, Spec.specInt(LinkedHashMap(), "a", null, null, 5L))
    }

    @Test
    fun 表の形と全角() {
        Table.needColumns(listOf(listOf("1", "2")), 2)
        val e = assertThrows(HikariKitError::class.java) { Table.needColumns(listOf(listOf("1")), 2) }
        assertEquals(ErrorKind.PROTOCOL, e.kind)
        assertEquals("AB 12", Table.fullwidthAsciiToHalf("ＡＢ　１２"))
    }
}
