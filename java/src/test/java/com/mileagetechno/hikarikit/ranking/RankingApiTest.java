package com.mileagetechno.hikarikit.ranking;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 順位・ABC 分析の個別の確かめ（Python の test_ranking.py の API テスト）。 */
class RankingApiTest {
    private static List<String> l(String... s) {
        return Arrays.asList(s);
    }

    @Test
    void 順位() {
        assertEquals(l("1", "2", "2", "4"), Rank.rank(l("5", "20", "20", "50"), 1, 0));
        assertEquals(l("1.0", "2.5", "2.5", "4.0"), Rank.rank(l("50", "20", "20", "5"), 0, 2));
    }

    @Test
    void abc分析() {
        List<List<String>> r = Abc.classify(Arrays.asList(l("a", "500"), l("b", "300"), l("c", "100"), l("d", "60"), l("e", "40")),
                "a=70;b=90");
        StringBuilder sb = new StringBuilder();
        for (List<String> x : r) {
            sb.append(x.get(5));
        }
        assertEquals("ABBCC", sb.toString());
        HikariKitError e = assertThrows(HikariKitError.class, () -> Abc.classify(Arrays.asList(l("a", "1")), "a=70"));
        assertEquals("!INVALID@b", e.code());
    }
}
