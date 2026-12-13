package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.money.KanjiNumbers
import com.mileagetechno.hikarikit.money.Rounding
import com.mileagetechno.hikarikit.money.Tax

/** money モジュールの関数。 */
object MoneyFns {
    private fun mode(a: Array<Any?>, k: Int): Rounding = Rounding.ofCode(argI(a, k))

    private fun invoice(a: Array<Any?>): Any {
        val md = mode(a, 2) // 列挙の番号が先（docs/boundary-rules.md の 4）
        val lines = ArrayList<Tax.Line>()
        for (row in argTable(a, 0)) {
            if (row.size != 2) throw ProtocolException("行は 税率|金額 の 2 列です")
            val rate = Codec.cellLong(row[0])
            val amount = Codec.cellLong(row[1])
            // 税率が int に入らなくても範囲外（0〜100 の外）には変わりない
            val r = if (rate > Int.MAX_VALUE) Int.MAX_VALUE else if (rate < Int.MIN_VALUE) Int.MIN_VALUE else rate.toInt()
            lines.add(Tax.Line(r, amount))
        }
        return Tax.invoice(lines, argB(a, 1), md).map { t -> listOf(t.rate.toString(), t.net.toString(), t.tax.toString(), t.gross.toString()) }
    }

    @JvmStatic
    fun register(r: Reg) {
        r.add("money.tax.round", "long long enum", "long") { a -> Tax.round(argL(a, 0), argL(a, 1), mode(a, 2)) }
        r.add("money.tax.tax_of_net", "long int enum", "long") { a -> Tax.taxOfNet(argL(a, 0), argI(a, 1), mode(a, 2)) }
        r.add("money.tax.gross_of_net", "long int enum", "long") { a -> Tax.grossOfNet(argL(a, 0), argI(a, 1), mode(a, 2)) }
        r.add("money.tax.tax_in_gross", "long int enum", "long") { a -> Tax.taxInGross(argL(a, 0), argI(a, 1), mode(a, 2)) }
        r.add("money.tax.net_of_gross", "long int enum", "long") { a -> Tax.netOfGross(argL(a, 0), argI(a, 1), mode(a, 2)) }
        r.add("money.tax.invoice", "table bool enum", "table") { a -> invoice(a) }
        r.add("money.kanji_numbers.to_kanji", "long", "string") { a -> KanjiNumbers.toKanji(argL(a, 0)) }
        r.add("money.kanji_numbers.to_daiji", "long", "string") { a -> KanjiNumbers.toDaiji(argL(a, 0)) }
        r.add("money.kanji_numbers.receipt_amount", "long", "string") { a -> KanjiNumbers.receiptAmount(argL(a, 0)) }
        r.add("money.kanji_numbers.with_commas", "long", "string") { a -> KanjiNumbers.withCommas(argL(a, 0)) }
    }
}
