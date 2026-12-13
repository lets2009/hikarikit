package com.mileagetechno.hikarikit.date;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/** 全言語共通の正解表（tests/vectors の CSV）を読む */
final class Vectors {
    private Vectors() {
    }

    static Path dir() {
        return Paths.get(System.getProperty("hikarikit.vectors", "../tests/vectors"));
    }

    /** 見出しとコメントを除いた行。各行は列の配列（末尾の空の列も残す） */
    static List<String[]> read(String name) throws IOException {
        List<String> lines = Files.readAllLines(dir().resolve(name), StandardCharsets.UTF_8);
        List<String[]> rows = new ArrayList<>();
        boolean header = true;
        for (String line : lines) {
            if (line.isEmpty() || line.startsWith("#")) {
                continue;
            }
            if (header) {
                header = false;
                continue;
            }
            rows.add(line.split(",", -1));
        }
        return rows;
    }

    static Set<LocalDate> extra(String s) {
        Set<LocalDate> set = new HashSet<>();
        if (!s.isEmpty()) {
            for (String t : s.split(";")) {
                set.add(LocalDate.parse(t));
            }
        }
        return set;
    }

    static BusinessCalendar calendar(String flags, String extra) {
        return BusinessCalendar.of(Integer.parseInt(flags)).withClosedDays(extra(extra));
    }
}
