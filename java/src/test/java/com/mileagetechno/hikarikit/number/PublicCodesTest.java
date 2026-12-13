package com.mileagetechno.hikarikit.number;

import static org.junit.jupiter.api.Assertions.assertTrue;

import java.util.ArrayList;
import java.util.List;
import java.util.function.Supplier;
import org.junit.jupiter.api.Test;

/** 全言語共通の正解表（tests/vectors/code_*.tsv）で照合する */
class PublicCodesTest {

    static String run(Supplier<Object> f) {
        try {
            return String.valueOf(f.get());
        } catch (HikariKitNumberException e) {
            return "!INVALID";
        }
    }

    static void check(List<String> ng, String expect, String got, String label) {
        if (!expect.equals(got)) {
            ng.add(label + " 期待=" + expect + " 結果=" + got);
        }
    }

    static String b(boolean v) {
        return v ? "1" : "0";
    }

    @Test
    void 地方公共団体コード() throws Exception {
        List<String> ng = new ArrayList<>();
        int n = 0;
        for (String[] r : NumberVectorsTest.read("code_lg.tsv")) {
            check(ng, r[1], b(PublicCodes.isValidLocalGovernmentCode(r[0])), "lg [" + r[0] + "]");
            n++;
        }
        for (String[] r : NumberVectorsTest.read("code_lg_check.tsv")) {
            check(ng, r[1], run(() -> PublicCodes.localGovernmentCodeCheckDigit(r[0])), "lg cd [" + r[0] + "]");
        }
        assertTrue(n > 1900);
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 学校コード() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : NumberVectorsTest.read("code_school.tsv")) {
            check(ng, r[1], b(PublicCodes.isValidSchoolCode(r[0])), "school strict [" + r[0] + "]");
            check(ng, r[2], b(PublicCodes.isValidSchoolCode(r[0], true)), "school lenient [" + r[0] + "]");
        }
        for (String[] r : NumberVectorsTest.read("code_school_check.tsv")) {
            check(ng, r[1], run(() -> PublicCodes.schoolCodeCheckDigit(r[0])), "school cd [" + r[0] + "]");
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 保険者番号と都道府県() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : NumberVectorsTest.read("code_insurer.tsv")) {
            check(ng, r[1], b(PublicCodes.isValidInsurerNumber(r[0])), "insurer [" + r[0] + "]");
        }
        for (String[] r : NumberVectorsTest.read("code_prefecture.tsv")) {
            String got = PublicCodes.prefectureName(r[0]);
            check(ng, r[1], got == null ? "!INVALID" : got, "pref [" + r[0] + "]");
        }
        check(ng, "!INVALID", run(() -> PublicCodes.insurerNumberCheckDigit("011300")), "insurer cd 6");
        check(ng, "2", run(() -> PublicCodes.insurerNumberCheckDigit("0113001")), "insurer cd");
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }
}
