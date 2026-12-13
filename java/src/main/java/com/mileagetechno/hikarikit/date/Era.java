package com.mileagetechno.hikarikit.date;

import java.time.LocalDate;

/** 元号 */
public enum Era {
    /** 明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う） */
    MEIJI("明治", 'M', LocalDate.of(1868, 1, 25)),
    TAISHO("大正", 'T', LocalDate.of(1912, 7, 30)),
    SHOWA("昭和", 'S', LocalDate.of(1926, 12, 25)),
    HEISEI("平成", 'H', LocalDate.of(1989, 1, 8)),
    REIWA("令和", 'R', LocalDate.of(2019, 5, 1));

    private final String kanji;
    private final char letter;
    private final LocalDate start;

    Era(String kanji, char letter, LocalDate start) {
        this.kanji = kanji;
        this.letter = letter;
        this.start = start;
    }

    /** "令和" */
    public String kanji() {
        return kanji;
    }

    /** 'R' */
    public char letter() {
        return letter;
    }

    /** 元号の始まりの日 */
    public LocalDate start() {
        return start;
    }

    /** C 版の元号番号（明治=1 … 令和=5） */
    public int code() {
        return ordinal() + 1;
    }
}
