package com.mileagetechno.hikarikit.number

import com.mileagetechno.hikarikit.Vectors
import com.mileagetechno.hikarikit.Vectors.check
import com.mileagetechno.hikarikit.Vectors.failIfAny
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

/** 全言語共通の正解表（tests/vectors/number_*.tsv・code_*.tsv）で照合する */
class NumberTest {

    private fun valid(kind: String, s: String): Boolean = when (kind) {
        "mynumber" -> CheckDigits.isValidMyNumber(s)
        "corporate" -> CheckDigits.isValidCorporateNumber(s)
        "invoice" -> CheckDigits.isValidInvoiceNumber(s)
        "gtin" -> CheckDigits.isValidGtin(s)
        "luhn" -> CheckDigits.isValidLuhn(s)
        else -> throw IllegalArgumentException(kind)
    }

    private fun checkDigit(kind: String, body: String): String =
        try {
            when (kind) {
                "mynumber" -> CheckDigits.myNumberCheckDigit(body)
                "corporate" -> CheckDigits.corporateNumberCheckDigit(body)
                "gtin" -> CheckDigits.gtinCheckDigit(body)
                "luhn" -> CheckDigits.luhnCheckDigit(body)
                else -> throw IllegalArgumentException(kind)
            }.toString()
        } catch (e: HikariKitNumberException) {
            "!INVALID"
        }

    private fun run(f: () -> Any?): String =
        try {
            f().toString()
        } catch (e: HikariKitNumberException) {
            "!INVALID"
        }

    private fun b(v: Boolean) = if (v) "1" else "0"

    @Test
    fun 番号の検査() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("number_valid.tsv")) check(ng, r[2], b(valid(r[0], r[1])), "${r[0]} [${r[1]}]")
        failIfAny(ng)
    }

    @Test
    fun 検査用数字の計算() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("number_check.tsv")) check(ng, r[2], checkDigit(r[0], r[1]), "${r[0]} [${r[1]}]")
        failIfAny(ng)
    }

    @Test
    fun 正規化() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("number_normalize.tsv")) check(ng, r[1], CheckDigits.normalize(r[0]), "[${r[0]}]")
        failIfAny(ng)
    }

    @Test
    fun 電話番号() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in Vectors.readTsv("number_phone.tsv")) {
            check(ng, r[1], run { PhoneNumbers.formatPhone(r[0]) }, "[${r[0]}]")
            if (PhoneNumbers.isValidPhone(r[0]) == r[1].startsWith("!")) ng.add("isValidPhone [${r[0]}]")
            n++
        }
        assertTrue(n > 400)
        failIfAny(ng)
    }

    @Test
    fun 郵便番号() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("number_postal.tsv")) check(ng, r[1], run { PhoneNumbers.formatPostalCode(r[0]) }, "[${r[0]}]")
        failIfAny(ng)
    }

    @Test
    fun nullは偽() {
        assertTrue(
            !CheckDigits.isValidMyNumber(null) && !CheckDigits.isValidCorporateNumber(null) &&
                !CheckDigits.isValidInvoiceNumber(null) && !CheckDigits.isValidGtin(null) && !CheckDigits.isValidLuhn(null),
        )
        assertNull(CheckDigits.normalize(null))
        assertTrue(!PhoneNumbers.isValidPhone(null))
        assertTrue(CheckDigits.isValidInvoiceNumber(CheckDigits.normalize("Ｔ７０００－０１２０－５０００２")))
    }

    @Test
    fun 地方公共団体コード() {
        val ng = ArrayList<String>()
        var n = 0
        for (r in Vectors.readTsv("code_lg.tsv")) {
            check(ng, r[1], b(PublicCodes.isValidLocalGovernmentCode(r[0])), "lg [${r[0]}]")
            n++
        }
        for (r in Vectors.readTsv("code_lg_check.tsv")) {
            check(ng, r[1], run { PublicCodes.localGovernmentCodeCheckDigit(r[0]) }, "lg cd [${r[0]}]")
        }
        assertTrue(n > 1900)
        failIfAny(ng)
    }

    @Test
    fun 学校コード() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("code_school.tsv")) {
            check(ng, r[1], b(PublicCodes.isValidSchoolCode(r[0])), "school strict [${r[0]}]")
            check(ng, r[2], b(PublicCodes.isValidSchoolCode(r[0], true)), "school lenient [${r[0]}]")
        }
        for (r in Vectors.readTsv("code_school_check.tsv")) {
            check(ng, r[1], run { PublicCodes.schoolCodeCheckDigit(r[0]) }, "school cd [${r[0]}]")
        }
        failIfAny(ng)
    }

    @Test
    fun 保険者番号と都道府県() {
        val ng = ArrayList<String>()
        for (r in Vectors.readTsv("code_insurer.tsv")) check(ng, r[1], b(PublicCodes.isValidInsurerNumber(r[0])), "insurer [${r[0]}]")
        for (r in Vectors.readTsv("code_prefecture.tsv")) {
            check(ng, r[1], PublicCodes.prefectureName(r[0]) ?: "!INVALID", "pref [${r[0]}]")
        }
        check(ng, "!INVALID", run { PublicCodes.insurerNumberCheckDigit("011300") }, "insurer cd 6")
        check(ng, "2", run { PublicCodes.insurerNumberCheckDigit("0113001") }, "insurer cd")
        failIfAny(ng)
    }
}
