package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.b;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.text.Cp932;
import com.mileagetechno.hikarikit.text.Kana;
import com.mileagetechno.hikarikit.text.Zengin;
import com.mileagetechno.hikarikit.text.HikariKitTextException;

/** text モジュールの関数。 */
public final class TextFns {
    private TextFns() {
    }

    public static void register(Reg r) {
        r.addErrMap(e -> e instanceof HikariKitTextException ? "!INVALID@" + ((HikariKitTextException) e).getIndex() : null);
        r.add("text.kana.to_hankaku", "string int", "string", a -> Kana.toHankaku(s(a, 0), i(a, 1)));
        r.add("text.kana.to_zenkaku", "string int", "string", a -> Kana.toZenkaku(s(a, 0), i(a, 1)));
        r.add("text.kana.hiragana_to_katakana", "string", "string", a -> Kana.hiraganaToKatakana(s(a, 0)));
        r.add("text.kana.katakana_to_hiragana", "string", "string", a -> Kana.katakanaToHiragana(s(a, 0)));
        r.add("text.zengin.to_zengin", "string bool", "string", a -> Zengin.toZengin(s(a, 0), b(a, 1)));
        r.add("text.zengin.to_zengin_bytes", "string bool", "bytes", a -> Zengin.toZenginBytes(s(a, 0), b(a, 1)));
        r.add("text.zengin.account_name", "string bool", "string", a -> Zengin.accountName(s(a, 0), b(a, 1)));
        r.add("text.cp932.find_non_cp932", "string", "int", a -> Cp932.findNonCp932(s(a, 0)));
        r.add("text.cp932.is_cp932", "string", "bool", a -> Cp932.isCp932(s(a, 0)));
        r.add("text.cp932.to_cp932_safe", "string", "string", a -> Cp932.toCp932Safe(s(a, 0)));
    }
}
