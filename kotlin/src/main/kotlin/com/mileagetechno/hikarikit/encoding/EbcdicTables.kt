package com.mileagetechno.hikarikit.encoding

import com.mileagetechno.hikarikit.ComErrorCodes
import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** EBCDIC（日本語）の表（EbcdicData の本文）を読んで、CCSID ごとの変換器にする。最初に使うときに 1 回だけ読む。 */
internal object EbcdicTables {
    private val CCSIDS = intArrayOf(37, 290, 930, 939, 1390, 1399)
    private val CODECS = HashMap<Int, TableCodec>()

    /** 漢字の表の 1 つのコードの 1 件（文字の並びと印）。 */
    private class D(val cps: IntArray, val flag: Int)

    private val SB = HashMap<Int, ArrayList<TableEntry>>()
    private val DB = HashMap<Int, LinkedHashMap<Int, ArrayList<D>>>()
    private val CC = HashMap<Int, Map<String, String>>()

    private fun parseCps(tok: String): IntArray {
        val parts = tok.split("+")
        return IntArray(parts.size) { parts[it].toInt(16) }
    }

    private fun copy(m: LinkedHashMap<Int, ArrayList<D>>): LinkedHashMap<Int, ArrayList<D>> {
        val out = LinkedHashMap<Int, ArrayList<D>>()
        for ((k, v) in m) out[k] = ArrayList(v)
        return out
    }

    init {
        val t = EbcdicData.text()
        var kind = ""
        var num = 0
        var deltaSeen = HashSet<Int>()
        var pos = 0
        val n = t.length
        while (pos < n) {
            var e = t.indexOf('\n', pos)
            if (e < 0) e = n
            val line = t.substring(pos, e)
            pos = e + 1
            if (line.isEmpty()) continue
            if (line[0] == '[') {
                val close = line.indexOf(']')
                val head = line.substring(1, close).split(" ")
                kind = head[0]
                num = head[1].toInt()
                val rest = line.substring(close + 1).trim()
                if (kind == "sbcs") {
                    SB[num] = ArrayList()
                } else if (kind == "dbcs") {
                    if (num == 930) {
                        DB[930] = LinkedHashMap()
                    } else {
                        DB[1390] = copy(DB[930]!!)
                        deltaSeen = HashSet()
                    }
                } else {
                    val spec = HashMap<String, String>()
                    for (x in rest.split(" ")) {
                        val eq = x.indexOf('=')
                        spec[x.substring(0, eq)] = x.substring(eq + 1)
                    }
                    CC[num] = spec
                }
                continue
            }
            if (kind == "sbcs") {
                val f = line.split(" ")
                SB[num]!!.add(TableEntry(f[0].toInt(16), parseCps(f[1]), f[2].toInt()))
                continue
            }
            val m = DB[if (num == 930) 930 else 1390]!!
            if (line[0] == '-') {
                m.remove(line.substring(1).toInt(16))
                continue
            }
            val f = line.split(" ")
            val code = f[0].toInt(16)
            val cps = parseCps(f[1])
            val cnt = f[2].toInt()
            val flag = f[3].toInt()
            for (k in 0 until cnt) {
                val c = code + k
                if (num != 930 && !deltaSeen.contains(c)) {
                    deltaSeen.add(c)
                    m[c] = ArrayList()
                }
                var lst = m[c]
                if (lst == null) {
                    lst = ArrayList()
                    m[c] = lst
                }
                lst.add(D(IntArray(cps.size) { cps[it] + k }, flag))
            }
        }
    }

    /** CCSID の変換器（37・290・930・939・1390・1399 以外は !INVALID）。 */
    @Synchronized
    fun codec(ccsid: Int): TableCodec {
        if (!CCSIDS.contains(ccsid)) throw HikariKitError.invalidMsg("CCSID が不正です", ComErrorCodes.BAD_ENUM)
        var c = CODECS[ccsid]
        if (c == null) {
            val spec = CC[ccsid]!!
            val dn = spec["dbcs"]!!
            val dent = ArrayList<TableEntry>()
            val kanji = dn != "-"
            if (kanji) {
                for ((code, lst) in DB[dn.toInt()]!!) {
                    for (d in lst) dent.add(TableEntry(code, d.cps, d.flag))
                }
            }
            c = TableCodec(SB[spec["sbcs"]!!.toInt()]!!, dent, if (kanji) 0x0E else -1, if (kanji) 0x0F else -1)
            CODECS[ccsid] = c
        }
        return c
    }
}
