package com.mileagetechno.hikarikit.number;

import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

class NumberGapTest {
    @Test
    void 郵便番号はnullを受けない() {
        assertThrows(HikariKitNumberException.class, () -> PhoneNumbers.formatPostalCode(null));
    }
}
