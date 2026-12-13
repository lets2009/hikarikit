package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.nayose.Nayose

/** 名寄せモジュールの関数。 */
object NayoseFns {
    private fun parts(input: String): List<List<String>> {
        val p = Nayose.companyParts(input)
        return listOf(listOf(p.type.toString(), p.position.toString(), p.body))
    }

    @JvmStatic
    fun register(r: Reg) {
        r.add("nayose.nayose.normalize_text", "string int", "string") { a -> Nayose.normalizeText(argS(a, 0), argI(a, 1)) }
        r.add("nayose.nayose.normalize_company", "string int enum", "string") { a ->
            Nayose.normalizeCompany(argS(a, 0), argI(a, 1), argI(a, 2))
        }
        r.add("nayose.nayose.company_parts", "string", "table") { a -> parts(argS(a, 0)) }
        r.add("nayose.nayose.normalize_person", "string int", "string") { a -> Nayose.normalizePerson(argS(a, 0), argI(a, 1)) }
        r.add("nayose.nayose.normalize_kana", "string int", "string") { a -> Nayose.normalizeKana(argS(a, 0), argI(a, 1)) }
        r.add("nayose.nayose.normalize_address", "string int", "string") { a -> Nayose.normalizeAddress(argS(a, 0), argI(a, 1)) }
        r.add("nayose.nayose.standard_kanji", "string", "string") { a -> Nayose.standardKanji(argS(a, 0)) }
    }
}
