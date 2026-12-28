package com.mileagetechno.hikarikit.bizcore

import java.math.BigInteger

/**
 * spec（`名前=値;名前=値`）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む。
 * 空の文字列は空の指定・空の要素は読み飛ばす・空白は取り除かない・`=` の無い要素と名前が空の要素は !INVALID@spec・
 * 知らない名前と同じ名前が 2 回は !INVALID@名前・必須の名前が無いのは !INVALID@名前。
 */
object Spec {
    /** spec を {名前: 値の文字列} にする（書いた順）。where は「=」の無い要素の場所（既定 "spec"）。 */
    fun parse(text: String?, allowed: Collection<String>, required: Collection<String>, where: String): Map<String, String> =
        parseWith(text, { allowed.contains(it) }, required, where)

    /** [parse] の名前の判定を関数で渡す版（名前を決めない spec 用）。 */
    fun parseWith(text: String?, isAllowed: (String) -> Boolean, required: Collection<String>, where: String): Map<String, String> {
        val out = LinkedHashMap<String, String>()
        if (text != null && text.isNotEmpty()) {
            var start = 0
            while (start <= text.length) {
                var end = text.indexOf(';', start)
                if (end < 0) end = text.length
                val part = text.substring(start, end)
                start = end + 1
                if (part.isEmpty()) continue
                val eq = part.indexOf('=')
                if (eq <= 0) throw HikariKitError.invalid(where, "spec の書き方が不正です", BizcoreErrorCodes.SPEC_SYNTAX)
                val name = part.substring(0, eq)
                if (!isAllowed(name) || out.containsKey(name)) throw HikariKitError.invalid(name, "spec の名前が不正です", BizcoreErrorCodes.SPEC_UNKNOWN_NAME)
                out[name] = part.substring(eq + 1)
            }
        }
        for (name in required) {
            if (!out.containsKey(name)) throw HikariKitError.invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SPEC_MISSING_NAME)
        }
        return out
    }

    fun parse(text: String?, allowed: Collection<String>, required: Collection<String>): Map<String, String> =
        parse(text, allowed, required, "spec")

    fun parse(text: String?, vararg allowed: String): Map<String, String> =
        parse(text, allowed.toList(), emptyList(), "spec")

    /** spec の整数。無ければ !INVALID@名前。lo・hi は null なら検査しない。 */
    fun specInt(spec: Map<String, String>, name: String, lo: Long?, hi: Long?): Long {
        if (!spec.containsKey(name)) throw HikariKitError.invalid(name, "spec に必要な名前がありません", BizcoreErrorCodes.SPEC_MISSING_NAME)
        return Num.parseAsciiInt(spec[name], lo, hi, name, false)
    }

    /** spec の整数。無ければ dflt。hi を超えたとき rangeIsError なら !RANGE。 */
    fun specInt(spec: Map<String, String>, name: String, lo: Long?, hi: Long?, dflt: Long, rangeIsError: Boolean): Long {
        if (!spec.containsKey(name)) return dflt
        return Num.parseAsciiInt(spec[name], lo, hi, name, rangeIsError)
    }

    fun specInt(spec: Map<String, String>, name: String, lo: Long?, hi: Long?, dflt: Long): Long =
        specInt(spec, name, lo, hi, dflt, false)
}
