package com.mileagetechno.hikarikit.doitsu;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** 2 件の点数。{@link #getScore()} は 0〜100。項目ごとの点は {@link #getPoints()}（比べなかった項目は null）。 */
public final class PairScore {
    private final int score;
    private final List<Integer> columns;
    private final List<Integer> points;

    PairScore(int score, List<Integer> columns, List<Integer> points) {
        this.score = score;
        this.columns = Collections.unmodifiableList(new ArrayList<Integer>(columns));
        this.points = Collections.unmodifiableList(new ArrayList<Integer>(points));
    }

    public int getScore() {
        return score;
    }

    /** spec の fields の順の列の番号。 */
    public List<Integer> getColumns() {
        return columns;
    }

    /** spec の fields の順の項目ごとの点（比べなかった項目は null）。 */
    public List<Integer> getPoints() {
        return points;
    }

    /** 項目ごとの点を {@code 列:点} を {@code ,} でつないだ文字列にする（比べなかった項目は {@code 列:-}）。 */
    public String detail() {
        return Score.detail(columns, points);
    }

    @Override
    public boolean equals(Object o) {
        if (!(o instanceof PairScore)) {
            return false;
        }
        PairScore p = (PairScore) o;
        return score == p.score && columns.equals(p.columns) && points.equals(p.points);
    }

    @Override
    public int hashCode() {
        return 31 * (31 * score + columns.hashCode()) + points.hashCode();
    }

    /** {@code 点数|項目ごとの点}。 */
    @Override
    public String toString() {
        return score + "|" + detail();
    }
}
