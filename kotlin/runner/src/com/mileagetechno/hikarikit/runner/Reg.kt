package com.mileagetechno.hikarikit.runner

import java.time.LocalDate

/** 関数の表の 1 件。types は引数の型の並び（末尾 ? は省略可）。 */
class Entry(val types: List<String>, val ret: String, val fn: Fn)

/** 例外 → エラーの表記（!RANGE など）。自分のものでなければ null。 */
typealias ErrMap = (Throwable) -> String?

/** 関数の表への登録口。 */
class Reg(private val map: MutableMap<String, Entry>, private val mappers: MutableList<ErrMap>) {
    fun addErrMap(m: ErrMap) {
        mappers.add(m)
    }

    /** 場所つきの誤りなど、ほかより先に見る対応を足す。 */
    fun addErrMapFirst(m: ErrMap) {
        mappers.add(0, m)
    }

    /** types は空白区切りの型の並び。末尾 ? は省略可。 */
    fun add(id: String, types: String, ret: String, fn: Fn) {
        map[id] = Entry(if (types.isEmpty()) emptyList() else types.split(" "), ret, fn)
    }
}

// ---- 引数の取り出し ----
fun argI(a: Array<Any?>, k: Int): Int = (a[k] as Number).toInt()

fun argL(a: Array<Any?>, k: Int): Long = (a[k] as Number).toLong()

fun argS(a: Array<Any?>, k: Int): String = a[k] as String

fun argB(a: Array<Any?>, k: Int): Boolean = a[k] as Boolean

fun argD(a: Array<Any?>, k: Int): LocalDate = a[k] as LocalDate

@Suppress("UNCHECKED_CAST")
fun argDates(a: Array<Any?>, k: Int): List<LocalDate> = a[k] as List<LocalDate>

@Suppress("UNCHECKED_CAST")
fun argTable(a: Array<Any?>, k: Int): List<List<String>> = a[k] as List<List<String>>

fun argBytes(a: Array<Any?>, k: Int): ByteArray = a[k] as ByteArray

/** 一覧の引数（list:string・list:int・list:long）の取り出し。 */
fun argStrs(a: Array<Any?>, k: Int): List<String> = (a[k] as List<*>).map { it as String }

fun argInts(a: Array<Any?>, k: Int): List<Int> = (a[k] as List<*>).map { it as Int }

fun argLongs(a: Array<Any?>, k: Int): List<Long> = (a[k] as List<*>).map { it as Long }

/** 番号から列挙の値を選ぶ。範囲外は !INVALID */
fun <T> byIndex(v: Array<T>, n: Int): T {
    if (n < 0 || n >= v.size) throw Err.badEnum(n.toLong())
    return v[n]
}
