package com.mileagetechno.hikarikit.datescalc;

import static org.junit.jupiter.api.Assertions.assertThrows;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

/** 実行役の日付は 0001〜9999 年だけなので、LocalDate の範囲外の年（0 年・10000 年）は単体テストで確かめる。 */
class DateCoreG1Test {
    @Test
    void ordOfは0001年より前をRANGEにする() {
        assertThrows(HikariKitCalcException.class, () -> DateCore.ordOf(LocalDate.of(0, 12, 31)));
    }

    @Test
    void ordOfは9999年より後をRANGEにする() {
        assertThrows(HikariKitCalcException.class, () -> DateCore.ordOf(LocalDate.of(10000, 1, 1)));
    }
}
