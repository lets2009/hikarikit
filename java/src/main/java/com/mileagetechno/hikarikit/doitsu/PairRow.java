package com.mileagetechno.hikarikit.doitsu;

import java.util.Arrays;
import java.util.List;

/** しきい値以上だった組。{@code a} &lt; {@code b}（件番号。1 始まり）。 */
public final class PairRow {
    private final int a;
    private final int b;
    private final int score;
    private final String detail;

    public PairRow(int a, int b, int score, String detail) {
        this.a = a;
        this.b = b;
        this.score = score;
        this.detail = detail;
    }

    public int getA() {
        return a;
    }

    public int getB() {
        return b;
    }

    public int getScore() {
        return score;
    }

    /** 項目ごとの点（{@code 列:点} を {@code ,} でつないだもの。比べなかった項目は {@code 列:-}）。 */
    public String getDetail() {
        return detail;
    }

    public List<String> toList() {
        return Arrays.asList(String.valueOf(a), String.valueOf(b), String.valueOf(score), detail);
    }

    @Override
    public boolean equals(Object o) {
        return o instanceof PairRow && toList().equals(((PairRow) o).toList());
    }

    @Override
    public int hashCode() {
        return toList().hashCode();
    }

    @Override
    public String toString() {
        return "PairRow(" + a + ", " + b + ", " + score + ", " + detail + ")";
    }
}
