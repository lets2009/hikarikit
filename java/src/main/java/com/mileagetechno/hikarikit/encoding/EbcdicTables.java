package com.mileagetechno.hikarikit.encoding;

import com.mileagetechno.hikarikit.ComErrorCodes;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/** EBCDIC（日本語）の表（EbcdicData の本文）を読んで、CCSID ごとの変換器にする。最初に使うときに 1 回だけ読む。 */
final class EbcdicTables {
    private EbcdicTables() {
    }

    private static final int[] CCSIDS = {37, 290, 930, 939, 1390, 1399};
    private static final Map<Integer, TableCodec> CODECS = new HashMap<Integer, TableCodec>();

    private static int[] parseCps(String tok) {
        String[] parts = tok.split("\\+", -1);
        int[] out = new int[parts.length];
        for (int i = 0; i < parts.length; i++) {
            out[i] = Integer.parseInt(parts[i], 16);
        }
        return out;
    }

    /** 漢字の表の 1 つのコードの 1 件（文字の並びと印）。 */
    private static final class D {
        final int[] cps;
        final int flag;

        D(int[] cps, int flag) {
            this.cps = cps;
            this.flag = flag;
        }
    }

    private static Map<Integer, List<D>> copy(Map<Integer, List<D>> m) {
        Map<Integer, List<D>> out = new LinkedHashMap<Integer, List<D>>();
        for (Map.Entry<Integer, List<D>> e : m.entrySet()) {
            out.put(e.getKey(), new ArrayList<D>(e.getValue()));
        }
        return out;
    }

    private static final Map<Integer, List<TableCodec.Entry>> SB = new HashMap<Integer, List<TableCodec.Entry>>();
    private static final Map<Integer, Map<Integer, List<D>>> DB = new HashMap<Integer, Map<Integer, List<D>>>();
    private static final Map<Integer, Map<String, String>> CC = new HashMap<Integer, Map<String, String>>();

    static {
        String t = EbcdicData.text();
        String kind = null;
        int num = 0;
        Set<Integer> deltaSeen = new HashSet<Integer>();
        int pos = 0;
        int n = t.length();
        while (pos < n) {
            int e = t.indexOf('\n', pos);
            if (e < 0) {
                e = n;
            }
            String line = t.substring(pos, e);
            pos = e + 1;
            if (line.isEmpty()) {
                continue;
            }
            if (line.charAt(0) == '[') {
                int close = line.indexOf(']');
                String[] head = line.substring(1, close).split(" ");
                kind = head[0];
                num = Integer.parseInt(head[1]);
                String rest = line.substring(close + 1).trim();
                if (kind.equals("sbcs")) {
                    SB.put(Integer.valueOf(num), new ArrayList<TableCodec.Entry>());
                } else if (kind.equals("dbcs")) {
                    if (num == 930) {
                        DB.put(Integer.valueOf(930), new LinkedHashMap<Integer, List<D>>());
                    } else {
                        DB.put(Integer.valueOf(1390), copy(DB.get(Integer.valueOf(930))));
                        deltaSeen = new HashSet<Integer>();
                    }
                } else {
                    Map<String, String> spec = new HashMap<String, String>();
                    for (String x : rest.split(" ")) {
                        int eq = x.indexOf('=');
                        spec.put(x.substring(0, eq), x.substring(eq + 1));
                    }
                    CC.put(Integer.valueOf(num), spec);
                }
                continue;
            }
            if (kind.equals("sbcs")) {
                String[] f = line.split(" ");
                SB.get(Integer.valueOf(num)).add(new TableCodec.Entry(Integer.parseInt(f[0], 16), parseCps(f[1]),
                        Integer.parseInt(f[2])));
                continue;
            }
            Map<Integer, List<D>> m = DB.get(Integer.valueOf(num == 930 ? 930 : 1390));
            if (line.charAt(0) == '-') {
                m.remove(Integer.valueOf(Integer.parseInt(line.substring(1), 16)));
                continue;
            }
            String[] f = line.split(" ");
            int code = Integer.parseInt(f[0], 16);
            int[] cps = parseCps(f[1]);
            int cnt = Integer.parseInt(f[2]);
            int flag = Integer.parseInt(f[3]);
            for (int k = 0; k < cnt; k++) {
                int c = code + k;
                if (num != 930 && !deltaSeen.contains(Integer.valueOf(c))) {
                    deltaSeen.add(Integer.valueOf(c));
                    m.put(Integer.valueOf(c), new ArrayList<D>());
                }
                List<D> lst = m.get(Integer.valueOf(c));
                if (lst == null) {
                    lst = new ArrayList<D>();
                    m.put(Integer.valueOf(c), lst);
                }
                int[] shifted = new int[cps.length];
                for (int j = 0; j < cps.length; j++) {
                    shifted[j] = cps[j] + k;
                }
                lst.add(new D(shifted, flag));
            }
        }
    }

    /** CCSID の変換器（37・290・930・939・1390・1399 以外は !INVALID）。 */
    static synchronized TableCodec codec(int ccsid) {
        boolean ok = false;
        for (int c : CCSIDS) {
            if (c == ccsid) {
                ok = true;
            }
        }
        if (!ok) {
            throw HikariKitError.invalidMsg("CCSID が不正です", ComErrorCodes.BAD_ENUM);
        }
        TableCodec c = CODECS.get(Integer.valueOf(ccsid));
        if (c == null) {
            Map<String, String> spec = CC.get(Integer.valueOf(ccsid));
            String dn = spec.get("dbcs");
            List<TableCodec.Entry> dent = new ArrayList<TableCodec.Entry>();
            boolean kanji = !dn.equals("-");
            if (kanji) {
                for (Map.Entry<Integer, List<D>> e : DB.get(Integer.valueOf(Integer.parseInt(dn))).entrySet()) {
                    for (D d : e.getValue()) {
                        dent.add(new TableCodec.Entry(e.getKey().intValue(), d.cps, d.flag));
                    }
                }
            }
            c = new TableCodec(SB.get(Integer.valueOf(Integer.parseInt(spec.get("sbcs")))), dent, kanji ? 0x0E : -1,
                    kanji ? 0x0F : -1);
            CODECS.put(Integer.valueOf(ccsid), c);
        }
        return c;
    }
}
