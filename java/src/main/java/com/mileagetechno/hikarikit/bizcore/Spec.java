package com.mileagetechno.hikarikit.bizcore;

import java.math.BigInteger;
import java.util.Arrays;
import java.util.Collection;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * spec（{@code 名前=値;名前=値}）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む。
 * 空の文字列は空の指定・空の要素は読み飛ばす・空白は取り除かない・{@code =} の無い要素と名前が空の要素は !INVALID@spec・
 * 知らない名前と同じ名前が 2 回は !INVALID@名前・必須の名前が無いのは !INVALID@名前。
 */
public final class Spec {
    private Spec() {
    }

    /** spec を {名前: 値の文字列} にする（書いた順）。where は「=」の無い要素の場所（既定 "spec"）。 */
    public static Map<String, String> parse(String text, Collection<String> allowed, Collection<String> required, String where) {
        Map<String, String> out = new LinkedHashMap<String, String>();
        if (text != null && !text.isEmpty()) {
            int start = 0;
            while (start <= text.length()) {
                int end = text.indexOf(';', start);
                if (end < 0) {
                    end = text.length();
                }
                String part = text.substring(start, end);
                start = end + 1;
                if (part.isEmpty()) {
                    continue;
                }
                int eq = part.indexOf('=');
                if (eq <= 0) {
                    throw HikariKitError.invalid(where, "spec の書き方が不正です", BizcoreErrorCodes.SPEC_SYNTAX);
                }
                String name = part.substring(0, eq);
                if (!allowed.contains(name) || out.containsKey(name)) {
                    throw HikariKitError.invalid(name, "spec の名前が不正です", BizcoreErrorCodes.SPEC_UNKNOWN_NAME);
                }
                out.put(name, part.substring(eq + 1));
            }
        }
        for (String name : required) {
            if (!out.containsKey(name)) {
                throw HikariKitError.invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SPEC_MISSING_NAME);
            }
        }
        return out;
    }

    public static Map<String, String> parse(String text, Collection<String> allowed, Collection<String> required) {
        return parse(text, allowed, required, "spec");
    }

    public static Map<String, String> parse(String text, String... allowed) {
        return parse(text, Arrays.asList(allowed), Arrays.<String>asList(), "spec");
    }

    /** spec の整数。無ければ !INVALID@名前。lo・hi は null なら検査しない。 */
    public static long specInt(Map<String, String> spec, String name, Long lo, Long hi) {
        if (!spec.containsKey(name)) {
            throw HikariKitError.invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SPEC_MISSING_NAME);
        }
        return Num.parseAsciiInt(spec.get(name), lo, hi, name, false);
    }

    /** spec の整数。無ければ dflt。hi を超えたとき rangeIsError なら !RANGE。 */
    public static long specInt(Map<String, String> spec, String name, Long lo, Long hi, long dflt, boolean rangeIsError) {
        if (!spec.containsKey(name)) {
            return dflt;
        }
        return Num.parseAsciiInt(spec.get(name), lo, hi, name, rangeIsError);
    }

    public static long specInt(Map<String, String> spec, String name, Long lo, Long hi, long dflt) {
        return specInt(spec, name, lo, hi, dflt, false);
    }
}
