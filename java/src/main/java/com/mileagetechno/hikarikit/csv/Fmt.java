package com.mileagetechno.hikarikit.csv;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.List;

/** CSV の読み書きの共通部品（区切り・引用符・全体の読み取り）。標準ライブラリの csv も浮動小数点も使わない。 */
final class Fmt {
    private Fmt() {
    }

    static final int MAX_COL = 16384;
    static final int MAX_ROW = 1048576;
    static final int MAX_RECORDS = 1000000;
    static final String BOM = "﻿";

    /** 区切り delim の番号 → 区切りの文字（0 {@code ,}・1 タブ・2 {@code ;}・3 {@code |}）。それ以外は !INVALID。 */
    static char delim(int d) {
        switch (d) {
            case 0:
                return ',';
            case 1:
                return '\t';
            case 2:
                return ';';
            case 3:
                return '|';
            default:
                throw HikariKitError.invalidMsg("区切りの番号が不正です", ComErrorCodes.BAD_ENUM);
        }
    }

    static boolean digits(String t) {
        if (t.isEmpty()) {
            return false;
        }
        for (int i = 0; i < t.length(); i++) {
            if (t.charAt(i) < '0' || t.charAt(i) > '9') {
                return false;
            }
        }
        return true;
    }

    /** {@code -?[0-9]+(\.[0-9]+)?} の形か。 */
    static boolean isPlainNumber(String s) {
        String t = s.startsWith("-") ? s.substring(1) : s;
        if (t.isEmpty()) {
            return false;
        }
        int dot = t.indexOf('.');
        if (dot >= 0) {
            return digits(t.substring(0, dot)) && digits(t.substring(dot + 1));
        }
        return digits(t);
    }

    static String quote(String s, char d, int mode) {
        if (mode < 0 || mode > 2) {
            throw HikariKitError.invalidMsg("引用の番号が不正です", ComErrorCodes.BAD_ENUM);
        }
        boolean need = s.indexOf(d) >= 0 || s.indexOf('"') >= 0 || s.indexOf('\r') >= 0 || s.indexOf('\n') >= 0;
        if (mode == 1) {
            need = true;
        } else if (mode == 2) {
            need = need || !(s.isEmpty() || isPlainNumber(s));
        }
        return need ? "\"" + s.replace("\"", "\"\"") + "\"" : s;
    }

    /** text → 件（行）の並び。!PARSE: 閉じていない引用符・閉じ引用符のあとの余計な文字。件数が 1,000,000 超は !RANGE。 */
    static List<List<String>> parseRecords(String text, char d) {
        List<List<String>> recs = new ArrayList<List<String>>();
        int i = 0;
        int n = text.length();
        while (i < n) {
            List<String> row = new ArrayList<String>();
            while (true) {
                if (i < n && text.charAt(i) == '"') {
                    i++;
                    StringBuilder buf = new StringBuilder();
                    while (true) {
                        if (i >= n) {
                            throw HikariKitError.parse("引用符が閉じていません", null, CsvErrorCodes.UNCLOSED_QUOTE);
                        }
                        char c = text.charAt(i);
                        if (c == '"') {
                            if (i + 1 < n && text.charAt(i + 1) == '"') {
                                buf.append('"');
                                i += 2;
                                continue;
                            }
                            i++;
                            break;
                        }
                        buf.append(c);
                        i++;
                    }
                    row.add(buf.toString());
                    if (i < n && text.charAt(i) != d && text.charAt(i) != '\r' && text.charAt(i) != '\n') {
                        throw HikariKitError.parse("閉じ引用符のあとに余計な文字があります", null, CsvErrorCodes.TEXT_AFTER_QUOTE);
                    }
                } else {
                    int j = i;
                    while (j < n && text.charAt(j) != d && text.charAt(j) != '\r' && text.charAt(j) != '\n') {
                        j++;
                    }
                    row.add(text.substring(i, j));
                    i = j;
                }
                if (i < n && text.charAt(i) == d) {
                    i++;
                    if (i >= n) {
                        row.add("");
                        break;
                    }
                    continue;
                }
                break;
            }
            recs.add(row);
            if (recs.size() > MAX_RECORDS) {
                throw HikariKitError.range("行が多すぎます", CsvErrorCodes.TOO_MANY_RECORDS);
            }
            if (i < n) {
                if (text.charAt(i) == '\r') {
                    i += (i + 1 < n && text.charAt(i + 1) == '\n') ? 2 : 1;
                } else {
                    i++;
                }
            }
        }
        return recs;
    }

    static List<List<String>> sheetParse(String text, int delim, boolean bom) {
        char d = delim(delim);
        if (bom && text.startsWith(BOM)) {
            text = text.substring(1);
        }
        return parseRecords(text, d);
    }
}
