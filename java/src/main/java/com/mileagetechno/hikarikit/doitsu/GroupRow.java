package com.mileagetechno.hikarikit.doitsu;

import java.util.Arrays;
import java.util.List;

/** 束ねの結果の 1 行（1 件ぶん）。件番号は 1 始まり。相手が無いときは相手の件番号・点数とも 0。 */
public final class GroupRow {
    private final int index;
    private final int cluster;
    private final int representative;
    private final int representativeScore;
    private final int partner;
    private final int partnerScore;

    public GroupRow(int index, int cluster, int representative, int representativeScore, int partner, int partnerScore) {
        this.index = index;
        this.cluster = cluster;
        this.representative = representative;
        this.representativeScore = representativeScore;
        this.partner = partner;
        this.partnerScore = partnerScore;
    }

    public int getIndex() {
        return index;
    }

    /** まとまりの番号（まとまりの中で最も小さい件番号）。 */
    public int getCluster() {
        return cluster;
    }

    /** 代表の件番号（まとまりの中で最も小さい件番号）。 */
    public int getRepresentative() {
        return representative;
    }

    /** 代表との点数（代表自身は 100）。 */
    public int getRepresentativeScore() {
        return representativeScore;
    }

    /** 同じとみなした相手のうち点数が最も高いもの（同点は件番号の小さい方）。無ければ 0。 */
    public int getPartner() {
        return partner;
    }

    public int getPartnerScore() {
        return partnerScore;
    }

    public List<String> toList() {
        return Arrays.asList(String.valueOf(index), String.valueOf(cluster), String.valueOf(representative),
                String.valueOf(representativeScore), String.valueOf(partner), String.valueOf(partnerScore));
    }

    @Override
    public boolean equals(Object o) {
        return o instanceof GroupRow && toList().equals(((GroupRow) o).toList());
    }

    @Override
    public int hashCode() {
        return toList().hashCode();
    }

    @Override
    public String toString() {
        return "GroupRow(" + String.join(", ", toList()) + ")";
    }
}
