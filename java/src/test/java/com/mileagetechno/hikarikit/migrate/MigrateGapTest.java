package com.mileagetechno.hikarikit.migrate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import org.junit.jupiter.api.Test;

class MigrateGapTest {
    @Test
    void このモジュールの例外でないものは種類を持たず場所つきにもしない() {
        IllegalStateException other = new IllegalStateException("x");
        assertNull(MigrateCore.kindOf(other));
        assertEquals(other, assertThrows(IllegalStateException.class, () -> MigrateCore.at(other, "1:1")));
    }

    @Test
    void 既存の部品の呼び出しはこのモジュールと日付の例外をそのまま通す() {
        HikariKitError range = HikariKitError.range();
        assertEquals(range, assertThrows(HikariKitError.class, () -> MigrateCore.lib(() -> {
            throw range;
        })));
        HikariKitDateException d = new HikariKitDateException(HikariKitDateException.Kind.RANGE, "x");
        assertEquals(d, assertThrows(HikariKitDateException.class, () -> MigrateCore.lib(() -> {
            throw d;
        })));
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> MigrateCore.lib(() -> {
            throw new IllegalArgumentException("x");
        })).getKind());
    }

    @Test
    void 対になっていないサロゲートは不正() {
        MigrateCore.surrogateFree("a\uD842\uDFB7b");
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> MigrateCore.surrogateFree("a\uD842")).getKind());
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> MigrateCore.surrogateFree("a\uD842b")).getKind());
        assertEquals(ErrorKind.INVALID, assertThrows(HikariKitError.class, () -> MigrateCore.surrogateFree("\uDFB7")).getKind());
    }

    @Test
    void 桁あふれの検査の指定の数は数字だけ() {
        List<List<String>> table = Collections.singletonList(Arrays.asList("a"));
        List<List<String>> bad = Collections.singletonList(Arrays.asList("1", "chars", "x"));
        HikariKitError e = assertThrows(HikariKitError.class, () -> MigrateConvert.findOverflow(table, bad, ""));
        assertEquals("limits:1", e.getWhere());
        List<List<String>> big = Collections.singletonList(Arrays.asList("1", "chars", "1234567890"));
        assertEquals("limits:1", assertThrows(HikariKitError.class, () -> MigrateConvert.findOverflow(table, big, "")).getWhere());
    }
}
