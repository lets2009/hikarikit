package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorDetail
import java.time.LocalDate

/** 年齢・学年 */
object Ages {
    /**
     * 基準日時点の満年齢（年齢計算ニ関スル法律による。2/29 生まれは平年なら 3/1 に加算）。
     * 基準日が生年月日より前なら INVALID。
     */
    @JvmStatic
    fun age(birth: LocalDate, on: LocalDate): Int {
        try {
            return ageImpl(birth, on)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_AGES_AGE, arrayOf<Any?>(birth, on))
        }
    }

    private fun ageImpl(birth: LocalDate, on: LocalDate): Int {
        if (on.isBefore(birth)) {
            throw HikariKitDateException(HikariKitDateException.Kind.INVALID, "基準日が生年月日より前です", DateErrorCodes.BASE_BEFORE_BIRTH)
        }
        var age = on.year - birth.year
        if (on.monthValue * 100 + on.dayOfMonth < birth.monthValue * 100 + birth.dayOfMonth) {
            age--
        }
        return age
    }

    /** 小学校に入学する年（その年の 4 月に入学）。4/1 生まれは前の学年になる */
    @JvmStatic
    fun schoolEntryYear(birth: LocalDate): Int {
        try {
            return schoolEntryYearImpl(birth)
        } catch (lookEx: IllegalArgumentException) {
            throw ComErrorDetail.look(lookEx, DateErrorCodes.LOOK_AGES_SCHOOL_ENTRY_YEAR, arrayOf<Any?>(birth))
        }
    }

    private fun schoolEntryYearImpl(birth: LocalDate): Int {
        val md = birth.monthValue * 100 + birth.dayOfMonth
        return if (md <= 401) birth.year + 6 else birth.year + 7
    }
}
