package com.mileagetechno.hikarikit.report;

import com.mileagetechno.hikarikit.ComErrorDetail;
import static com.mileagetechno.hikarikit.bizcore.Scaled.fmtAns;
import static com.mileagetechno.hikarikit.bizcore.Scaled.needList;
import static com.mileagetechno.hikarikit.bizcore.Scaled.parseDec;
import static com.mileagetechno.hikarikit.bizcore.Scaled.rescale;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import com.mileagetechno.hikarikit.bizcore.Scaled.Dec;
import com.mileagetechno.hikarikit.bizcore.Spec;
import java.math.BigInteger;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.Map;

/** 改ページ（report.page.*）。行の種類の並び（D 明細・S1〜S8 小計・G 合計）から、ページの切れ目・ページ番号・繰越を出す。 */
public final class Page {
    private Page() {
    }

    private static final List<String> PAGE_KNOWN = Arrays.asList("head", "keep", "newpage");

    private static List<String> kinds(List<String> ks) {
        for (String k : ks) {
            boolean ok = k.equals("D") || k.equals("G") || (k.length() == 2 && k.charAt(0) == 'S' && k.charAt(1) >= '1' && k.charAt(1) <= '8');
            if (!ok) {
                throw HikariKitError.invalidMsg("行の種類が不正です", ReportErrorCodes.BAD_ROW_KIND);
            }
        }
        return ks;
    }

    /** 各ページの先頭の行（0 始まりの行番号）。 */
    private static List<Integer> pageStarts(List<String> kinds, int perPage, Map<String, String> sp) {
        int head = (int) Spec.specInt(sp, "head", 0L, (long) Util.PER_PAGE_MAX, 0L);
        long keep = Spec.specInt(sp, "keep", 0L, 1L, 1L);
        int newpage = (int) Spec.specInt(sp, "newpage", 0L, (long) Util.KEY_MAX, 0L);
        int cap = perPage - head;
        if (cap < 1) {
            throw HikariKitError.invalid("head", "見出しの行数が 1 ページの行数以上です", ReportErrorCodes.HEAD_TOO_LARGE);
        }
        int n = kinds.size();
        List<Integer> starts = new ArrayList<Integer>();
        if (n == 0) {
            return starts;
        }
        int pageStart = 0;
        starts.add(0);
        boolean forced = false;
        for (int i = 0; i < n; i++) {
            if (i > pageStart) {
                int cnt = i - pageStart;
                boolean newp = false;
                int j = i;
                if (forced) {
                    newp = true;
                } else if (cnt >= cap) {
                    newp = true;
                    if (keep == 1 && !kinds.get(i).equals("D")) {
                        int t = i;
                        while (t > pageStart + 1 && !kinds.get(t).equals("D")) {
                            t--;
                        }
                        if (kinds.get(t).equals("D")) {
                            j = t;
                        }
                    }
                }
                if (newp) {
                    starts.add(j);
                    pageStart = j;
                }
            }
            String k = kinds.get(i);
            forced = newpage > 0 && k.charAt(0) == 'S' && (k.charAt(1) - '0') <= newpage;
        }
        return starts;
    }

    private static int perPage(int v) {
        if (v < 1) {
            throw HikariKitError.invalidMsg("1 ページの行数は 1 以上です", ReportErrorCodes.PER_PAGE_TOO_SMALL);
        }
        if (v > Util.PER_PAGE_MAX) {
            throw HikariKitError.range("1 ページの行数は 1000 までです", ReportErrorCodes.PER_PAGE_TOO_LARGE);
        }
        return v;
    }

    /** 各ページの先頭の行番号（1 始まり）。spec: head（見出しの行数）・keep（小計・合計を明細から離さない）・newpage（この段以上の小計の後で改ページ）。 */
    public static List<Integer> breaks(List<String> kinds, int perPage, String spec) {
        try {
            return implBreaks(kinds, perPage, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_BREAKS, new Object[] {kinds, perPage, spec});
        }
    }

    private static List<Integer> implBreaks(List<String> kinds, int perPage, String spec) {
        List<String> ks = kinds(needList(kinds));
        int pp = perPage(perPage);
        Map<String, String> sp = Spec.parse(spec, PAGE_KNOWN, Util.NONE);
        List<Integer> out = new ArrayList<Integer>();
        for (int s : pageStarts(ks, pp, sp)) {
            out.add(s + 1);
        }
        return out;
    }

    /** 各行のページ番号（1 始まり）。 */
    public static List<Integer> numbers(List<String> kinds, int perPage, String spec) {
        try {
            return implNumbers(kinds, perPage, spec);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_NUMBERS, new Object[] {kinds, perPage, spec});
        }
    }

    private static List<Integer> implNumbers(List<String> kinds, int perPage, String spec) {
        List<String> ks = kinds(needList(kinds));
        int pp = perPage(perPage);
        Map<String, String> sp = Spec.parse(spec, PAGE_KNOWN, Util.NONE);
        List<Integer> starts = pageStarts(ks, pp, sp);
        List<Integer> out = new ArrayList<Integer>();
        int pg = 0;
        int nxt = 0;
        for (int i = 0; i < ks.size(); i++) {
            while (nxt < starts.size() && starts.get(nxt) <= i) {
                pg++;
                nxt++;
            }
            out.add(pg);
        }
        return out;
    }

    /** ページごとの繰越 {@code [ページ, 前から繰越, このページの計, 次へ繰越]}。金額の空欄は 0。 */
    public static List<List<String>> carry(List<String> amounts, List<Integer> pages) {
        try {
            return implCarry(amounts, pages);
        } catch (IllegalArgumentException lookEx) {
            throw ComErrorDetail.look(lookEx, ReportErrorCodes.LOOK_PAGE_CARRY, new Object[] {amounts, pages});
        }
    }

    private static List<List<String>> implCarry(List<String> amounts, List<Integer> pages) {
        List<String> items = needList(amounts);
        List<Integer> ps = needList(pages);
        if (items.size() != ps.size()) {
            throw HikariKitError.invalidMsg("件数が違います", ReportErrorCodes.COUNT_MISMATCH);
        }
        List<List<String>> out = new ArrayList<List<String>>();
        if (ps.isEmpty()) {
            return out;
        }
        boolean bad = ps.get(0) != 1;
        for (int i = 1; i < ps.size() && !bad; i++) {
            long d = (long) ps.get(i) - (long) ps.get(i - 1);
            if (d != 0 && d != 1) {
                bad = true;
            }
        }
        if (bad) {
            throw HikariKitError.invalidMsg("ページ番号は 1 から 0 か 1 ずつ増えます", ReportErrorCodes.BAD_PAGE_NUMBERS);
        }
        List<Dec> parsed = new ArrayList<Dec>();
        int s = 0;
        for (String a : items) {
            Dec d = a.isEmpty() ? null : parseDec(a);
            parsed.add(d);
            if (d != null) {
                s = Math.max(s, d.sc);
            }
        }
        List<BigInteger> xs = new ArrayList<BigInteger>();
        for (Dec d : parsed) {
            xs.add(d != null ? rescale(d.m, d.sc, s) : BigInteger.ZERO);
        }
        int npage = ps.get(ps.size() - 1);
        BigInteger[] tot = new BigInteger[npage + 1];
        java.util.Arrays.fill(tot, BigInteger.ZERO);
        for (int i = 0; i < ps.size(); i++) {
            tot[ps.get(i)] = tot[ps.get(i)].add(xs.get(i));
        }
        BigInteger cin = BigInteger.ZERO;
        for (int p = 1; p <= npage; p++) {
            BigInteger cout = cin.add(tot[p]);
            List<String> r = new ArrayList<String>();
            r.add(String.valueOf(p));
            r.add(fmtAns(cin, s));
            r.add(fmtAns(tot[p], s));
            r.add(fmtAns(cout, s));
            out.add(r);
            cin = cout;
        }
        return out;
    }
}
