package com.mileagetechno.hikarikit.validate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 行の間の検査の規則の表（空の行は実行役からは作れない）。 */
class ValidateBranchTest {
    @Test
    void 空の規則の行は不正() {
        List<List<String>> table = new ArrayList<List<String>>();
        table.add(Arrays.asList("a", "b"));
        List<List<String>> rules = new ArrayList<List<String>>();
        rules.add(new ArrayList<String>());
        HikariKitError e = assertThrows(HikariKitError.class, () -> TableCheck.checkRows(table, rules, ""));
        assertEquals(ErrorKind.INVALID, e.getKind());
        assertEquals("rules:1", e.getWhere());
    }
}
