package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.nayose.CompanyParts;
import com.mileagetechno.hikarikit.nayose.Nayose;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

/** 名寄せモジュールの関数。 */
public final class NayoseFns {
    private NayoseFns() {
    }

    private static List<List<String>> parts(String in) {
        CompanyParts p = Nayose.companyParts(in);
        List<List<String>> out = new ArrayList<List<String>>();
        out.add(Arrays.asList(String.valueOf(p.getType()), String.valueOf(p.getPosition()), p.getBody()));
        return out;
    }

    public static void register(Reg r) {
        r.add("nayose.nayose.normalize_text", "string int", "string", a -> Nayose.normalizeText(s(a, 0), i(a, 1)));
        r.add("nayose.nayose.normalize_company", "string int enum", "string",
                a -> Nayose.normalizeCompany(s(a, 0), i(a, 1), i(a, 2)));
        r.add("nayose.nayose.company_parts", "string", "table", a -> parts(s(a, 0)));
        r.add("nayose.nayose.normalize_person", "string int", "string", a -> Nayose.normalizePerson(s(a, 0), i(a, 1)));
        r.add("nayose.nayose.normalize_kana", "string int", "string", a -> Nayose.normalizeKana(s(a, 0), i(a, 1)));
        r.add("nayose.nayose.normalize_address", "string int", "string",
                a -> Nayose.normalizeAddress(s(a, 0), i(a, 1)));
        r.add("nayose.nayose.standard_kanji", "string", "string", a -> Nayose.standardKanji(s(a, 0)));
    }
}
