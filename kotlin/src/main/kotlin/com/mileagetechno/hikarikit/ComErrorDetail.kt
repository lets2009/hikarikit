package com.mileagetechno.hikarikit

import java.lang.reflect.Array as JArray
import java.math.BigInteger
import java.time.chrono.ChronoLocalDate
import java.time.chrono.ChronoLocalDateTime
import java.util.Calendar
import java.util.Date

/**
 * 【内部用。利用者は使わない】見る引数の文を受け取れる例外（各分野の例外が実装する）。
 * 例外の型が分野ごとの包みに分かれていて、部品がどの分野の型も参照しないために、公開の型にしてある。
 */
interface ComErrorTarget {
    /** エラー番号。無ければ null。 */
    val errorCode: String?

    /** 場所（`table:3` など）。場所を持たない例外は null。 */
    val where: String? get() = null

    /** 【内部用】文の末尾に足す文（空なら足さない）を置き直す。利用者は呼ばない。 */
    fun internalSetLook(detail: String?)
}

/**
 * 【内部用】エラーの文に「どの引数が、どんな値だったか」を足す部品。
 *
 * 各分野の公開の関数の出入口で、例外を受けて [look] に指定と引数を渡す。エラー番号から見る引数を選び、
 * 文の末尾に `（引数 taxable_income: 負の数）` を足す（`message` が返す）。例外の型・番号・種類・場所・スタックは変えない。
 * 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
 * 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md。エラーの起きないときは何もしない。
 */
internal object ComErrorDetail {
    /**
     * 例外に見る引数を付け直して、同じ例外を返す（投げ直すのは呼び出し側）。いちばん外側（利用者が呼んだ関数）の引数で書き直す。
     * 番号の無いエラー・指定に無い番号には付けない（前に付いたものは外す）。
     */
    fun look(e: IllegalArgumentException, spec: String, args: Array<Any?>): IllegalArgumentException {
        if (e !is ComErrorTarget) return e
        val code = e.errorCode ?: return e
        e.internalSetLook(detail(spec, code, args, e.where))
        return e
    }

    /** 足す文。見る引数が分からなければ空文字。候補が 2 つ以上でも、エラーの場所が引数の名前（`table:3` など）ならその 1 つにする。 */
    fun detail(spec: String, code: String, args: Array<Any?>, where: String?): String {
        val bar = spec.indexOf('|')
        val head = spec.substring(0, bar)
        var at: String? = null
        for (x in spec.substring(bar + 1).split(" ")) {
            val eq = x.indexOf('=')
            if (eq > 0 && x.substring(0, eq) == code) at = x.substring(eq + 1)
        }
        if (at == null) return ""
        val names = head.split(",")
        var idx = at.split(".").map { it.toInt() }
        if (where != null) {
            val w = where.substringBefore(':')
            val keep = idx.filter { bare(names[it]) == w }
            if (keep.isNotEmpty()) idx = keep
        }
        val sb = StringBuilder("（引数 ")
        var first = true
        for (i in idx) {
            if (i >= args.size) continue
            val n = names[i]
            val last = n[n.length - 1]
            if (!first) sb.append("、")
            first = false
            if (last == '-') sb.append(n, 0, n.length - 1) else sb.append(bare(n)).append(": ").append(shape(args[i], last == '='))
        }
        return sb.append("）").toString()
    }

    private fun bare(n: String): String = n.trimEnd('=', '-')

    private fun digits(s: String): String = if (s.startsWith("-")) s.substring(1) else s

    /** 値の書き方。show が真なら値、偽なら形だけ。 */
    fun shape(v: Any?, show: Boolean): String {
        when (v) {
            null -> return "値なし"
            is Boolean -> return if (show) v.toString() else "値"
            is Int, is Long, is Short, is Byte -> {
                val n = (v as Number).toLong()
                return if (show) n.toString() else if (n < 0) "負の数" else if (n == 0L) "0" else "${n.toString().length} 桁の数"
            }
            is BigInteger -> return if (show) v.toString() else if (v.signum() < 0) "負の数" else if (v.signum() == 0) "0" else "${digits(v.toString()).length} 桁の数"
            is CharSequence -> {
                val s = v.toString()
                return if (s.isEmpty()) "空の文字列" else "${s.codePointCount(0, s.length)} 文字"
            }
            is Char -> return "1 文字"
            is ByteArray -> return "${v.size} バイト"
            is ChronoLocalDate, is ChronoLocalDateTime<*>, is Date, is Calendar -> return "日付"
            is Collection<*> -> return "${v.size} 件"
            is Map<*, *> -> return "${v.size} 件"
        }
        return if (v.javaClass.isArray) "${JArray.getLength(v)} 件" else "値"
    }
}
