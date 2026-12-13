package com.mileagetechno.hikarikit.date

import java.time.LocalDate

/** 元号 */
enum class Era(
    /** "令和" */
    val kanji: String,
    /** 'R' */
    val letter: Char,
    /** 元号の始まりの日（明治は 1868-01-25 だが、本ライブラリは 1873-01-01 から扱う） */
    val start: LocalDate,
) {
    MEIJI("明治", 'M', LocalDate.of(1868, 1, 25)),
    TAISHO("大正", 'T', LocalDate.of(1912, 7, 30)),
    SHOWA("昭和", 'S', LocalDate.of(1926, 12, 25)),
    HEISEI("平成", 'H', LocalDate.of(1989, 1, 8)),
    REIWA("令和", 'R', LocalDate.of(2019, 5, 1));

    /** C 版の元号番号（明治=1 … 令和=5） */
    val code: Int get() = ordinal + 1
}
