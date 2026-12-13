package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.Vectors.check
import com.mileagetechno.hikarikit.Vectors.failIfAny
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test
import java.time.LocalDate

class AgesTest {
    @Test
    fun 満年齢() {
        for (r in Vectors.readCsv("age.csv")) {
            assertEquals(r[2].toInt(), Ages.age(LocalDate.parse(r[0]), LocalDate.parse(r[1])), "${r[0]} ${r[1]}")
        }
        assertThrows(HikariKitDateException::class.java) { Ages.age(LocalDate.of(2026, 12, 9), LocalDate.of(2026, 12, 8)) }
    }

    @Test
    fun 入学年() {
        for (r in Vectors.readCsv("school_entry.csv")) {
            assertEquals(r[1].toInt(), Ages.schoolEntryYear(LocalDate.parse(r[0])), r[0])
        }
    }
}

class WarekiTest {
    @Test
    fun 書式() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("wareki.csv")) {
            val d = LocalDate.parse(r[0])
            for (st in Wareki.Style.values()) {
                val expect = r[1 + st.ordinal]
                val got = try {
                    Wareki.format(d, st)
                } catch (e: HikariKitDateException) {
                    e.kind.name
                }
                if (expect != got) ng.add("${r[0]} $st 期待=$expect 結果=$got")
            }
        }
        failIfAny(ng)
    }

    @Test
    fun 読み取り() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in Vectors.readCsv("wareki_parse.csv")) {
            val got = try {
                Wareki.parse(r[0]).toString()
            } catch (e: HikariKitDateException) {
                e.kind.name
            }
            if (r[1] != got) ng.add("[${r[0]}] 期待=${r[1]} 結果=$got")
            n++
        }
        assertTrue(n > 0)
        failIfAny(ng)
    }

    @Test
    fun 元号と年() {
        assertEquals(Era.REIWA, Wareki.eraOf(LocalDate.of(2019, 5, 1)))
        assertEquals(1, Wareki.eraYear(LocalDate.of(2019, 5, 1)))
        assertEquals(LocalDate.of(1989, 1, 7), Wareki.toDate(Era.SHOWA, 64, 1, 7))
        assertEquals(
            HikariKitDateException.Kind.INVALID,
            assertThrows(HikariKitDateException::class.java) { Wareki.toDate(Era.SHOWA, 64, 1, 8) }.kind,
        )
        assertEquals(
            HikariKitDateException.Kind.PARSE,
            assertThrows(HikariKitDateException::class.java) { Wareki.parse(null) }.kind,
        )
        assertEquals("令和8年12月8日", Wareki.format(LocalDate.of(2026, 12, 8)))
        assertEquals(5, Era.REIWA.code)
        assertEquals('R', Era.REIWA.letter)
    }
}

class HolidaysTest {
    @Test
    fun 内閣府の表と全日一致する() {
        val expect = HashMap<LocalDate, String>()
        var maxYear = 0
        for (r in Vectors.readCsv("holidays.csv")) {
            val d = LocalDate.parse(r[0])
            expect[d] = r[1]
            maxYear = maxOf(maxYear, d.year)
        }
        val ng = ArrayList<String>()
        var days = 0
        var d = LocalDate.of(Holidays.MIN_YEAR, 1, 1)
        while (d.year <= maxYear) {
            val e = expect[d]
            val g = Holidays.nameOf(d)
            if (e != g) ng.add("$d 期待=$e 結果=$g")
            if (Holidays.isHoliday(d) != (e != null)) ng.add("$d isHoliday")
            days++
            d = d.plusDays(1)
        }
        failIfAny(ng, 20)
        assertTrue(days > 26000)
    }

    @Test
    fun 範囲外はRANGE() {
        val e = assertThrows(HikariKitDateException::class.java) { Holidays.nameOf(LocalDate.of(1954, 12, 31)) }
        assertEquals(HikariKitDateException.Kind.RANGE, e.kind)
        assertThrows(HikariKitDateException::class.java) { Holidays.isHoliday(LocalDate.of(2100, 1, 1)) }
    }

    @Test
    fun 公表前の年は予測として妥当な数() {
        for (y in 2028..Holidays.MAX_YEAR) {
            var cnt = 0
            var d = LocalDate.of(y, 1, 1)
            while (d.year == y) {
                if (Holidays.isHoliday(d)) cnt++
                d = d.plusDays(1)
            }
            assertTrue(cnt in 16..22, "$y 年 $cnt")
        }
        assertEquals("成人の日", Holidays.nameOf(LocalDate.of(2028, 1, 10)))
        assertEquals("休日", Holidays.nameOf(LocalDate.of(2032, 9, 21)))
    }

    /** 春分・秋分の整数計算は、元の浮動小数点の式（Java 版と同じ）と 1900〜2099 年で一致する */
    @Test
    fun 春分秋分の整数計算は浮動小数点の式と一致する() {
        for (y in 1900..2099) {
            val v = if (y <= 1979) (20.8357 + 0.242194 * (y - 1980) - (y - 1983) / 4).toInt()
            else (20.8431 + 0.242194 * (y - 1980) - (y - 1980) / 4).toInt()
            val a = if (y <= 1979) (23.2588 + 0.242194 * (y - 1980) - (y - 1983) / 4).toInt()
            else (23.2488 + 0.242194 * (y - 1980) - (y - 1980) / 4).toInt()
            assertEquals(v, Holidays.vernalEquinox(y), "春分 $y")
            assertEquals(a, Holidays.autumnalEquinox(y), "秋分 $y")
        }
    }
}

class BusinessCalendarTest {
    private fun cal(flags: String, extra: String) =
        BusinessCalendar.of(flags.toInt()).withClosedDays(Vectors.parseDates(extra))

    /** 日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）。 */
    private fun ev(f: () -> Any): Any =
        try {
            f()
        } catch (e: HikariKitDateException) {
            e.kind.name
        }

    @Test
    fun 営業日の判定() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("bd_is.csv")) {
            val got = ev { cal(r[1], r[2]).isBusinessDay(LocalDate.parse(r[0])) }
            check(ng, r[3], if (got is Boolean) (if (got) 1 else 0) else got, "is ${r[0]} flags=${r[1]}")
        }
        failIfAny(ng)
    }

    @Test
    fun n営業日後() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("bd_add.csv")) {
            val got = ev { cal(r[2], r[3]).addBusinessDays(LocalDate.parse(r[0]), r[1].toInt()) }
            check(ng, r[4], got, "add ${r[0]} n=${r[1]} flags=${r[2]}")
        }
        failIfAny(ng)
    }

    @Test
    fun 寄せ() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("bd_adjust.csv")) {
            val got = ev { cal(r[2], r[3]).adjust(LocalDate.parse(r[0]), Adjust.ofCode(r[1].toInt())) }
            check(ng, r[4], got, "adjust ${r[0]} mode=${r[1]}")
        }
        failIfAny(ng)
    }

    @Test
    fun 営業日数() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("bd_count.csv")) {
            val got = ev { cal(r[2], r[3]).countBusinessDays(LocalDate.parse(r[0]), LocalDate.parse(r[1])) }
            check(ng, r[4], got, "count ${r[0]}〜${r[1]}")
        }
        failIfAny(ng)
    }

    @Test
    fun 締め日と支払日() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("payment.csv")) {
            val got = ev {
                cal(r[5], r[6]).paymentDate(
                    LocalDate.parse(r[0]), r[1].toInt(), r[2].toInt(), r[3].toInt(), Adjust.ofCode(r[4].toInt()),
                )
            }
            check(ng, r[7], got, "payment ${r.joinToString(",")}")
        }
        failIfAny(ng)
    }

    @Test
    fun 月のn番目の営業日() {
        val ng = ArrayList<String>()
        for (r in Vectors.readCsv("bd_nth.csv")) {
            val got = try {
                cal(r[3], r[4]).nthBusinessDayOfMonth(r[0].toInt(), r[1].toInt(), r[2].toInt()).toString()
            } catch (e: HikariKitDateException) {
                e.kind.name
            }
            check(ng, r[5], got, "nth ${r[0]}-${r[1]} n=${r[2]} flags=${r[3]}")
        }
        failIfAny(ng)
        assertEquals(LocalDate.of(2026, 12, 28), BusinessCalendar.GOVERNMENT.lastBusinessDayOfMonth(2026, 12))
        assertEquals(LocalDate.of(2027, 1, 4), BusinessCalendar.GOVERNMENT.firstBusinessDayOfMonth(2027, 1))
    }

    @Test
    fun エラー() {
        assertEquals(
            HikariKitDateException.Kind.RANGE,
            assertThrows(HikariKitDateException::class.java) { BusinessCalendar.STANDARD.isBusinessDay(LocalDate.of(2100, 1, 4)) }.kind,
        )
        assertTrue(BusinessCalendar.of(0).isBusinessDay(LocalDate.of(2100, 1, 4)))
        assertThrows(HikariKitDateException::class.java) { BusinessCalendar.STANDARD.addBusinessDays(LocalDate.of(2099, 12, 30), 5) }
        assertThrows(HikariKitDateException::class.java) { Adjust.ofCode(9) }
        assertThrows(HikariKitDateException::class.java) {
            BusinessCalendar.STANDARD.paymentDate(LocalDate.of(2026, 1, 1), -1, 1, 0, Adjust.NONE)
        }
        // 毎日休み → 無限ループせず INVALID
        val all = ArrayList<LocalDate>()
        var d = LocalDate.of(2026, 1, 1)
        while (d.year == 2026) {
            all.add(d)
            d = d.plusDays(1)
        }
        all.add(LocalDate.of(2027, 1, 1))
        assertEquals(
            HikariKitDateException.Kind.INVALID,
            assertThrows(HikariKitDateException::class.java) {
                BusinessCalendar.of(0).withClosedDays(all).addBusinessDays(LocalDate.of(2025, 12, 31), 1)
            }.kind,
        )
    }
}
