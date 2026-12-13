package com.mileagetechno.hikarikit.tsugo;

import java.util.Arrays;
import java.util.List;

/**
 * 突合の結果の 1 行。状態（{@link #MATCH} など）、左・右の件番号（1 始まり。無い側は 0）、
 * 違った比べる項目の番号（{@code ,} でつないだもの。無ければ空）。
 */
public final class MatchRow {
    public static final String MATCH = "MATCH";
    public static final String DIFF = "DIFF";
    public static final String LEFT = "LEFT";
    public static final String RIGHT = "RIGHT";
    public static final String BAD = "BAD";

    private final String status;
    private final int left;
    private final int right;
    private final String columns;

    public MatchRow(String status, int left, int right, String columns) {
        this.status = status;
        this.left = left;
        this.right = right;
        this.columns = columns;
    }

    public String getStatus() {
        return status;
    }

    public int getLeft() {
        return left;
    }

    public int getRight() {
        return right;
    }

    public String getColumns() {
        return columns;
    }

    /** 結果の表の 1 行（状態・左の件番号・右の件番号・違った列）。 */
    public List<String> toList() {
        return Arrays.asList(status, String.valueOf(left), String.valueOf(right), columns);
    }

    @Override
    public boolean equals(Object o) {
        if (!(o instanceof MatchRow)) {
            return false;
        }
        return toList().equals(((MatchRow) o).toList());
    }

    @Override
    public int hashCode() {
        return toList().hashCode();
    }

    @Override
    public String toString() {
        return "MatchRow(" + status + ", " + left + ", " + right + ", " + columns + ")";
    }
}
