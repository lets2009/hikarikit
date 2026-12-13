package com.mileagetechno.hikarikit.date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class AgesTest {

    @Test
    void 満年齢() throws Exception {
        for (String[] r : Vectors.read("age.csv")) {
            assertEquals(Integer.parseInt(r[2]), Ages.age(LocalDate.parse(r[0]), LocalDate.parse(r[1])), r[0] + " " + r[1]);
        }
        assertThrows(HikariKitDateException.class, () -> Ages.age(LocalDate.of(2026, 12, 9), LocalDate.of(2026, 12, 8)));
    }

    @Test
    void 入学年() throws Exception {
        for (String[] r : Vectors.read("school_entry.csv")) {
            assertEquals(Integer.parseInt(r[1]), Ages.schoolEntryYear(LocalDate.parse(r[0])), r[0]);
        }
    }
}
