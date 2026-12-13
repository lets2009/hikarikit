package com.mileagetechno.hikarikit.number;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

/** 実行役（文字列は null を渡せない）から呼べない null の入口を確かめる。 */
class PublicCodesG1Test {
    @Test
    void 学校コードの検査数字はnullを受けない() {
        assertThrows(HikariKitNumberException.class, () -> PublicCodes.schoolCodeCheckDigit(null));
    }

    @Test
    void 学校コードの検証はnullを偽にする() {
        assertFalse(PublicCodes.isValidSchoolCode(null, false));
        assertFalse(PublicCodes.isValidSchoolCode(null, true));
    }

    @Test
    void 保険者番号はnullを受けない() {
        assertFalse(PublicCodes.isValidInsurerNumber(null));
        assertThrows(HikariKitNumberException.class, () -> PublicCodes.insurerNumberCheckDigit(null));
    }
}
