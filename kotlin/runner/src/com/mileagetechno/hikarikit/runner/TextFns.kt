package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.text.Cp932
import com.mileagetechno.hikarikit.text.Kana
import com.mileagetechno.hikarikit.text.HikariKitTextException
import com.mileagetechno.hikarikit.text.Zengin

/** text モジュールの関数。 */
object TextFns {
    @JvmStatic
    fun register(r: Reg) {
        r.addErrMap { e -> if (e is HikariKitTextException) "!INVALID@" + e.index else null }
        r.add("text.kana.to_hankaku", "string int", "string") { a -> Kana.toHankaku(argS(a, 0), argI(a, 1)) }
        r.add("text.kana.to_zenkaku", "string int", "string") { a -> Kana.toZenkaku(argS(a, 0), argI(a, 1)) }
        r.add("text.kana.hiragana_to_katakana", "string", "string") { a -> Kana.hiraganaToKatakana(argS(a, 0)) }
        r.add("text.kana.katakana_to_hiragana", "string", "string") { a -> Kana.katakanaToHiragana(argS(a, 0)) }
        r.add("text.zengin.to_zengin", "string bool", "string") { a -> Zengin.toZengin(argS(a, 0), argB(a, 1)) }
        r.add("text.zengin.to_zengin_bytes", "string bool", "bytes") { a -> Zengin.toZenginBytes(argS(a, 0), argB(a, 1)) }
        r.add("text.zengin.account_name", "string bool", "string") { a -> Zengin.accountName(argS(a, 0), argB(a, 1)) }
        r.add("text.cp932.find_non_cp932", "string", "int") { a -> Cp932.findNonCp932(argS(a, 0)) }
        r.add("text.cp932.is_cp932", "string", "bool") { a -> Cp932.isCp932(argS(a, 0)) }
        r.add("text.cp932.to_cp932_safe", "string", "string") { a -> Cp932.toCp932Safe(argS(a, 0)) }
    }
}
